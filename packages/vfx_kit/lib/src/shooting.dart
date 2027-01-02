// Shooting: muzzle flashes (with their smoke and casings), tracers and
// shells in flight, blasts in three sizes, bullet hits on metal, earth,
// flesh and a shield, a miss, a charge glow, a reload glint and a burst
// raked across a row of targets.
//
// Guns point right as authored (`aimDegrees` 0) with the pivot on the
// muzzle; their anchor is `hand` (a game with the weapon's own muzzle
// point uses that). Shots that travel carry `reachMetres` and
// `travelSeconds` like the cast jets: the hit starts `travelSeconds`
// after the shot. Flashes and smoke are alpha blended with solid bright
// colours, so they read on a bright scene as well as a dark one; the
// energy ones are drawn white (dark rim, white core) and recoloured with
// [shootingTints].
import 'dart:math' as math;

import 'catching.dart';
import 'effect.dart';
import 'elements.dart';
import 'magic.dart' show magicTints;
import 'racing.dart' show racingFrame, tyreSmokePuff, tyreSmokes;
import 'rare_appear.dart';
import 'spells.dart' show vapeDark, vapeHoly, vapeWind;

part 'battle_more.dart';
part 'driving.dart';
part 'gun_fx.dart';
part 'hits.dart';
part 'looks.dart';
part 'junkyard.dart';
part 'monsters.dart';
part 'more.dart';
part 'round_fx.dart';
part 'row_blast.dart';
part 'spells_small.dart';
part 'walking.dart';
part 'wasteland.dart';
part 'weather.dart';
part 'worn.dart';

/// The colours the tintable shooting effects can be given.
const shootingTints = {...magicTints, 'green': 0xFF50E040};

const _hot = [
  Key(0, 0xFFFFFFFF),
  Key(0.45, 0xFFFFEE70),
  Key(0.8, 0xFFFFA020),
  Key(1, 0x00FF6010),
];
const _flame = [
  Key(0, 0xFFFFE850),
  Key(0.5, 0xFFFFB020),
  Key(0.85, 0xFFFF7010),
  Key(1, 0x00FF5008),
];
const _spark = [Key(0, 0xFFFFFFFF), Key(0.3, 0xFFFFE860), Key(1, 0x00FF8010)];
const _gunSmoke = [
  Key(0, 0xD0F4F0E8),
  Key(0.5, 0xA0C4C0C0),
  Key(1, 0x00A0A0A8),
];
const _brass = [Key(0, 0xFFFFE070), Key(0.8, 0xFFE0A030), Key(1, 0x00C08020)];

/// One shot's flash at the muzzle: the tongue forward with its white
/// heart, spikes out to the sides, the white core, [s] times the
/// pistol's, at [at] seconds. [back] adds two spikes raked backwards.
List<Emitter> _flash({
  double at = 0,
  double s = 1,
  double life = 0.085,
  double fan = 52,
  bool back = false,
}) => [
  for (final dir in [fan, -fan, if (back) 128.0, if (back) -128.0])
    Emitter(
      burst: 1,
      burstAt: at,
      lifeMin: life * 0.8,
      lifeMax: life * 0.8,
      speedMin: 0.8 * s,
      speedMax: 0.8 * s,
      direction: dir,
      offsetX: 0.1 * s * math.cos(dir * math.pi / 180),
      offsetY: 0.1 * s * math.sin(dir * math.pi / 180),
      sprite: SpriteShape.shard,
      size: [Key(0, 0.2 * s), Key(1, 0.26 * s)],
      colour: _flame,
    ),
  for (final (k, c) in [(1.0, _flame), (0.55, _hot)])
    Emitter(
      burst: 1,
      burstAt: at,
      lifeMin: life,
      lifeMax: life,
      speedMin: 0.9 * s,
      speedMax: 0.9 * s,
      direction: 0,
      offsetX: 0.12 * s * k,
      sprite: SpriteShape.flame,
      size: [Key(0, 0.2 * s * k), Key(1, 0.3 * s * k)],
      colour: c,
    ),
  Emitter(
    burst: 1,
    burstAt: at,
    lifeMin: life * 0.7,
    lifeMax: life * 0.7,
    size: [Key(0, 0.075 * s), Key(1, 0.11 * s)],
    colour: const [
      Key(0, 0xFFFFFFFF),
      Key(0.7, 0xFFFFF8C0),
      Key(1, 0x00FFE060),
    ],
  ),
];

/// A casing thrown up and back out of the breech, tumbling.
Emitter _casing({
  double at = 0,
  int n = 1,
  double rate = 0,
  double size = 0.07,
  List<Key<int>> colour = _brass,
}) => Emitter(
  burst: n,
  burstAt: at,
  rate: rate,
  offsetX: -0.12,
  offsetY: 0.03,
  lifeMin: 0.38,
  lifeMax: 0.46,
  speedMin: 2.0,
  speedMax: 2.7,
  direction: 112,
  spread: 22,
  gravity: -11,
  sprite: SpriteShape.streak,
  size: [Key(0, size)],
  colour: colour,
);

/// Pistol shot: a short flash, a few sparks, a puff and one casing.
final muzzleFlashSmall = VfxEffect(
  name: 'muzzle_flash_small',
  frames: 11,
  fps: 24,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.2,
  pivotX: 0.3,
  pivotY: 0.55,
  seed: 301,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: [
    const Emitter(
      burst: 4,
      burstAt: 0.03,
      offsetX: 0.08,
      lifeMin: 0.34,
      lifeMax: 0.43,
      speedMin: 0.5,
      speedMax: 1.3,
      direction: 6,
      spread: 46,
      gravity: 0.5,
      drag: 3.5,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.05), Key(0.5, 0.12), Key(1, 0.16)],
      sizeJitter: 0.3,
      colour: _gunSmoke,
      spinMin: 20,
      spinMax: 60,
    ),
    const Emitter(
      burst: 5,
      lifeMin: 0.1,
      lifeMax: 0.18,
      speedMin: 3.5,
      speedMax: 6,
      direction: 0,
      spread: 44,
      drag: 7,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.14), Key(1, 0.04)],
      colour: _spark,
    ),
    ..._flash(),
    _casing(at: 0.02),
  ],
);

/// Rapid fire (looping while the trigger is held): eight flashes a
/// second, stuttering in size, tracers flicking off, casings pouring out.
final muzzleFlashRapid = VfxEffect(
  name: 'muzzle_flash_rapid',
  frames: 12,
  fps: 24,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.4,
  pivotX: 0.3,
  pivotY: 0.58,
  seed: 302,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: [
    const Emitter(
      rate: 14,
      offsetX: 0.1,
      lifeMin: 0.3,
      lifeMax: 0.42,
      speedMin: 0.5,
      speedMax: 1.2,
      direction: 14,
      spread: 40,
      gravity: 0.7,
      drag: 3,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.035), Key(0.5, 0.08), Key(1, 0.11)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xB0F4F0E8), Key(0.5, 0x80C4C0C0), Key(1, 0x00A0A0A8)],
      spinMin: 20,
      spinMax: 60,
    ),
    for (final (i, s) in [1.0, 0.72, 0.92, 0.66].indexed) ...[
      ..._flash(at: i * 0.125, s: s, life: 0.06, fan: i.isEven ? 48 : 64),
      Emitter(
        burst: 1,
        burstAt: i * 0.125 + 0.01,
        offsetX: 0.25,
        offsetY: i.isEven ? 0.01 : -0.015,
        lifeMin: 0.045,
        lifeMax: 0.045,
        speedMin: 14,
        speedMax: 14,
        direction: i.isEven ? 1 : -1.5,
        sprite: SpriteShape.dot,
        stretch: 0.42,
        size: const [Key(0, 0.026)],
        colour: const [Key(0, 0xFFFFF4A0), Key(1, 0xC0FFC030)],
      ),
    ],
    _casing(rate: 8),
  ],
);

/// Shotgun: a wide flat flash, a fan of pellets, a fat cloud and one red
/// shell pumped out a moment later.
final muzzleFlashShotgun = VfxEffect(
  name: 'muzzle_flash_shotgun',
  frames: 13,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.8,
  pivotX: 0.24,
  pivotY: 0.56,
  seed: 303,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: [
    const Emitter(
      burst: 8,
      burstAt: 0.03,
      offsetX: 0.14,
      lifeMin: 0.42,
      lifeMax: 0.6,
      speedMin: 0.8,
      speedMax: 2.6,
      direction: 4,
      spread: 62,
      gravity: 0.45,
      drag: 3.6,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.08), Key(0.45, 0.22), Key(1, 0.28)],
      sizeJitter: 0.3,
      colour: _gunSmoke,
      spinMin: 20,
      spinMax: 50,
    ),
    const Emitter(
      burst: 10,
      offsetX: 0.1,
      lifeMin: 0.1,
      lifeMax: 0.15,
      speedMin: 9,
      speedMax: 12.5,
      direction: 0,
      spread: 30,
      drag: 4,
      sprite: SpriteShape.dot,
      stretch: 0.25,
      size: [Key(0, 0.03), Key(1, 0.02)],
      colour: [Key(0, 0xFFFFF8C0), Key(0.6, 0xFFFFC030), Key(1, 0x00FF8010)],
    ),
    ..._flash(s: 1.6, life: 0.11, fan: 34, back: true),
    _casing(
      at: 0.26,
      size: 0.1,
      colour: const [
        Key(0, 0xFFFF5038),
        Key(0.8, 0xFFD02820),
        Key(1, 0x00A01810),
      ],
    ),
  ],
);

/// Big cannon: a long tongue, jets out of both sides of the muzzle brake,
/// a shock ring and a rolling bank of smoke.
final muzzleFlashCannon = VfxEffect(
  name: 'muzzle_flash_cannon',
  frames: 17,
  fps: 16,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 3.8,
  pivotX: 0.32,
  pivotY: 0.54,
  seed: 304,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: [
    const Emitter(
      burst: 16,
      burstAt: 0.04,
      offsetX: 0.3,
      lifeMin: 0.7,
      lifeMax: 1.0,
      speedMin: 1.0,
      speedMax: 4.4,
      direction: 3,
      spread: 70,
      gravity: 0.4,
      drag: 3.2,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.16), Key(0.4, 0.42), Key(1, 0.56)],
      sizeJitter: 0.3,
      colour: [
        Key(0, 0xFFFFD890),
        Key(0.14, 0xF0E8D8C0),
        Key(0.55, 0xB0A8A098),
        Key(1, 0x00807C80),
      ],
      spinMin: 15,
      spinMax: 45,
    ),
    for (final d in [118.0, -118.0])
      Emitter(
        burst: 4,
        burstAt: 0.03,
        offsetX: 0.05,
        lifeMin: 0.4,
        lifeMax: 0.6,
        speedMin: 1.4,
        speedMax: 3.0,
        direction: d,
        spread: 24,
        drag: 4,
        sprite: SpriteShape.billow,
        size: const [Key(0, 0.07), Key(0.5, 0.2), Key(1, 0.26)],
        sizeJitter: 0.3,
        colour: _gunSmoke,
        spinMin: 15,
        spinMax: 45,
      ),
    const Emitter(
      burst: 1,
      lifeMin: 0.26,
      lifeMax: 0.26,
      offsetX: 0.2,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.2), Key(1, 0.95)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xC0FFF0C0), Key(1, 0x00FFD080)],
    ),
    const Emitter(
      burst: 12,
      offsetX: 0.2,
      lifeMin: 0.2,
      lifeMax: 0.4,
      speedMin: 5,
      speedMax: 10,
      direction: 0,
      spread: 46,
      drag: 5,
      gravity: -2,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.3), Key(1, 0.08)],
      colour: _spark,
    ),
    ..._flash(s: 4.2, life: 0.16, fan: 100),
  ],
);

/// Energy gun (tintable): a ring snapping open, a hot lance
/// forward, crackles and motes.
final _muzzleFlashEnergy = VfxEffect(
  name: 'muzzle_flash_energy',
  frames: 9,
  fps: 24,
  billboardMetres: 1.4,
  pivotX: 0.3,
  pivotY: 0.5,
  blend: BlendMode.alpha,
  seed: 305,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: _lit([
    (
      const Emitter(
        burst: 1,
        lifeMin: 0.2,
        lifeMax: 0.2,
        sprite: SpriteShape.ring,
        size: [Key(0, 0.08), Key(1, 0.4)],
        colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00808080)],
      ),
      1.25,
      0,
    ),
    (
      const Emitter(
        burst: 1,
        burstAt: 0.06,
        lifeMin: 0.22,
        lifeMax: 0.22,
        sprite: SpriteShape.ring,
        size: [Key(0, 0.05), Key(1, 0.26)],
        colour: [Key(0, 0xC0FFFFFF), Key(1, 0x00808080)],
      ),
      0,
      0,
    ),
    (
      const Emitter(
        burst: 1,
        lifeMin: 0.13,
        lifeMax: 0.13,
        speedMin: 1.5,
        speedMax: 1.5,
        direction: 0,
        offsetX: 0.16,
        sprite: SpriteShape.flame,
        size: [Key(0, 0.2), Key(1, 0.34)],
        colour: [Key(0, 0xFFFFFFFF), Key(0.6, 0xFFC0C0C0), Key(1, 0x00606060)],
      ),
      1.35,
      0.5,
    ),
    (
      const Emitter(
        burst: 6,
        lifeMin: 0.1,
        lifeMax: 0.2,
        speedMin: 1.2,
        speedMax: 2.6,
        outward: true,
        shape: EmitterShape.ring,
        radius: 0.1,
        drag: 4,
        sprite: SpriteShape.zap,
        size: [Key(0, 0.1), Key(1, 0.17)],
        colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00909090)],
      ),
      0,
      0,
    ),
    (
      const Emitter(
        burst: 1,
        lifeMin: 0.1,
        lifeMax: 0.1,
        sprite: SpriteShape.star,
        size: [Key(0, 0.24), Key(1, 0.4)],
        colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00B0B0B0)],
      ),
      1.25,
      0.5,
    ),
    (
      const Emitter(
        burst: 9,
        lifeMin: 0.22,
        lifeMax: 0.38,
        speedMin: 1.5,
        speedMax: 4,
        direction: 0,
        spread: 70,
        drag: 4,
        sprite: SpriteShape.dot,
        size: [Key(0, 0.035), Key(1, 0.015)],
        colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00808080)],
        twinkle: 0.5,
        twinkleHz: 9,
      ),
      0,
      0,
    ),
  ]),
);

/// Emitters made to read over bright scenes as well as dark ones: each
/// comes with how much bigger its dark rim is drawn behind everything (0:
/// none) and how big its white core is drawn on top (0: none; the core
/// keeps white when the effect is recoloured). Only for emitters with one
/// fixed place (no random spread), so rim, body and core line up.
List<Emitter> _lit(List<(Emitter, double, double)> parts) {
  Emitter again(Emitter e, double scale, int rgb, bool own) {
    final j = e.toJson();
    j['size'] = [
      for (final k in e.size) [k.t, k.value * scale],
    ];
    j['colour'] = [
      for (final k in e.colour) [k.t, argbHex((k.value & 0xFF000000) | rgb)],
    ];
    if (own) j['ownColour'] = true;
    return Emitter.fromJson(j);
  }

  return [
    for (final (e, rim, _) in parts)
      if (rim > 0) again(e, rim, 0x404040, false),
    for (final (e, _, _) in parts) e,
    for (final (e, _, core) in parts)
      if (core > 0) again(e, core, 0xFFFFFF, true),
  ];
}

/// How far the travelling shots are drawn to reach (the cast jets' too).
const shotReach = 2.5;

/// The frame, in metres, a shot reaching [reach] is drawn in (pivot 6%
/// in from the left, like the cast jets).
double _shotBoard(double reach) => (((reach + 0.6) / 0.94) * 10).ceil() / 10;

/// A slug flying along the aim: an ellipse [len] metres long and [r]
/// thick whose middle starts [from] metres out at [at] and moves at
/// [speed] for [secs].
Emitter _slug({
  required double from,
  required double speed,
  required double secs,
  required double len,
  required double r,
  required int colour,
  double at = 0,
  double y = 0,
  bool own = false,
}) => Emitter(
  ownColour: own,
  burst: 1,
  burstAt: at,
  offsetX: from,
  offsetY: y,
  lifeMin: secs + 0.004,
  lifeMax: secs + 0.004,
  speedMin: speed,
  speedMax: speed,
  direction: 0,
  sprite: SpriteShape.dot,
  stretch: (len / (2 * r) - 1) / speed,
  size: [Key(0, r)],
  colour: [Key(0, colour)],
);

/// A tracer round: a fat streak with a hot core, [len] metres long,
/// starting at the muzzle at [at] and arriving [secs] later, [y] off the
/// line.
List<Emitter> _tracer({
  double at = 0,
  double secs = 0.1,
  double y = 0,
  double len = 0.8,
  double r = 0.05,
  int outer = 0xFFFF9020,
  int inner = 0xFFFFF8C0,
  double innerPart = 0.5,
  bool own = false,
}) {
  final start = len / 2 + 0.05;
  final speed = (shotReach - len / 2 - start) / secs;
  return [
    _slug(
      from: start,
      speed: speed,
      secs: secs,
      len: len,
      r: r,
      colour: outer,
      at: at,
      y: y,
    ),
    _slug(
      from: start + len * 0.12,
      speed: speed,
      secs: secs,
      len: len * (innerPart > 0.5 ? 0.92 : 0.7),
      r: r * innerPart,
      colour: inner,
      own: own,
      at: at,
      y: y,
    ),
  ];
}

/// One tracer round from the muzzle to the target.
final tracerShot = VfxEffect(
  name: 'tracer_shot',
  frames: 4,
  fps: 30,
  blend: BlendMode.alpha,
  billboardMetres: _shotBoard(shotReach),
  pivotX: 0.06,
  seed: 311,
  aimDegrees: 0,
  anchor: 'hand',
  reachMetres: shotReach,
  travelSeconds: 0.1,
  emitters: _tracer(),
);

/// Three tracer rounds one after the other (rapid fire); the first lands
/// at `travelSeconds`, the others 0.07 s apart.
final tracerBurst = VfxEffect(
  name: 'tracer_burst',
  frames: 8,
  fps: 30,
  blend: BlendMode.alpha,
  billboardMetres: _shotBoard(shotReach),
  pivotX: 0.06,
  seed: 312,
  aimDegrees: 0,
  anchor: 'hand',
  reachMetres: shotReach,
  travelSeconds: 0.1,
  emitters: [
    ..._tracer(y: 0.03),
    ..._tracer(at: 0.07, y: -0.07),
    ..._tracer(at: 0.14, y: 0.09),
  ],
);

/// A cannon shell crossing to the target: the shell, its hot wake and a
/// thin line of smoke left behind.
final cannonShell = VfxEffect(
  name: 'cannon_shell',
  frames: 10,
  fps: 24,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: _shotBoard(shotReach),
  pivotX: 0.06,
  seed: 313,
  aimDegrees: 0,
  anchor: 'hand',
  reachMetres: shotReach,
  travelSeconds: 0.24,
  emitters: [
    const Emitter(
      rate: 60,
      emitFor: 0.24,
      drift: 8.6,
      offsetX: 0.1,
      lifeMin: 0.22,
      lifeMax: 0.34,
      speedMin: 0,
      speedMax: 0.3,
      direction: 90,
      spread: 360,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.05), Key(1, 0.12)],
      colour: [Key(0, 0xC0F0E8E0), Key(1, 0x00A0A0A8)],
    ),
    _slug(
      from: 0.1,
      speed: 8.6,
      secs: 0.24,
      len: 0.6,
      r: 0.08,
      colour: 0xFFFF8018,
    ),
    _slug(
      from: 0.2,
      speed: 8.6,
      secs: 0.24,
      len: 0.34,
      r: 0.05,
      colour: 0xFFFFE860,
    ),
    _slug(
      from: 0.44,
      speed: 8.6,
      secs: 0.24,
      len: 0.42,
      r: 0.105,
      colour: 0xFF3C3430,
    ),
    _slug(
      from: 0.45,
      speed: 8.6,
      secs: 0.24,
      len: 0.32,
      r: 0.065,
      colour: 0xFFF0D8A0,
    ),
  ],
);

/// A rocket flying to the target on a tail of flame, leaving a fat smoke
/// trail that hangs and thins after it has landed.
final rocketShot = VfxEffect(
  name: 'rocket_shot',
  frames: 15,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: _shotBoard(shotReach),
  pivotX: 0.06,
  seed: 314,
  aimDegrees: 0,
  anchor: 'hand',
  reachMetres: shotReach,
  travelSeconds: 0.42,
  emitters: [
    const Emitter(
      rate: 46,
      emitFor: 0.42,
      drift: 4.0,
      lifeMin: 0.3,
      lifeMax: 0.46,
      speedMin: 0.1,
      speedMax: 0.5,
      direction: 90,
      spread: 360,
      gravity: 0.5,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.08), Key(0.4, 0.17), Key(1, 0.22)],
      sizeJitter: 0.3,
      colour: [
        Key(0, 0xFFFFD070),
        Key(0.12, 0xE0F0ECE8),
        Key(0.6, 0xA0C0BCC0),
        Key(1, 0x00A0A0A8),
      ],
      spinMin: 20,
      spinMax: 60,
    ),
    const Emitter(
      rate: 60,
      emitFor: 0.42,
      drift: 4.0,
      offsetX: 0.04,
      lifeMin: 0.05,
      lifeMax: 0.08,
      speedMin: 0.5,
      speedMax: 1.5,
      direction: 180,
      spread: 16,
      sprite: SpriteShape.flame,
      size: [Key(0, 0.16), Key(1, 0.09)],
      colour: _hot,
    ),
    ..._rocket(
      (x, len, r, c) => _slug(
        from: 0.3 + x,
        speed: 4.0,
        secs: 0.42,
        len: len,
        r: r,
        colour: c,
      ),
    ),
  ],
);

/// An energy bolt to the target (tintable): a white-cored
/// lance with crackles and a string of motes behind it.
final _energyBoltShot = VfxEffect(
  name: 'energy_bolt_shot',
  frames: 6,
  fps: 30,
  billboardMetres: _shotBoard(shotReach),
  pivotX: 0.06,
  blend: BlendMode.alpha,
  seed: 315,
  aimDegrees: 0,
  anchor: 'hand',
  reachMetres: shotReach,
  travelSeconds: 0.16,
  emitters: [
    const Emitter(
      rate: 90,
      emitFor: 0.16,
      drift: 12.5,
      offsetX: 0.1,
      lifeMin: 0.08,
      lifeMax: 0.16,
      speedMin: 0.2,
      speedMax: 1.0,
      direction: 90,
      spread: 360,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.05), Key(1, 0.02)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00707070)],
    ),
    const Emitter(
      rate: 36,
      emitFor: 0.16,
      drift: 12.5,
      offsetX: 0.2,
      lifeMin: 0.05,
      lifeMax: 0.08,
      speedMin: 1,
      speedMax: 3,
      direction: 180,
      spread: 150,
      sprite: SpriteShape.zap,
      size: [Key(0, 0.16), Key(1, 0.22)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00909090)],
    ),
    ..._tracer(
      secs: 0.16,
      len: 0.96,
      r: 0.125,
      outer: 0xFF484848,
      inner: 0xFFFFFFFF,
      innerPart: 0.72,
    ),
    _tracer(secs: 0.16, len: 0.9, r: 0.09, inner: 0xFFFFFFFF, own: true)[1],
  ],
);

/// A rocket's parts from the tail forward (x of each one's middle from
/// the rocket's tail, its length, thickness and colour): fins, the white
/// body, the red nose.
List<Emitter> _rocket(
  Emitter Function(double x, double len, double r, int c) part,
) => [
  part(0.06, 0.13, 0.11, 0xFF7C8494),
  part(0.24, 0.44, 0.065, 0xFFF4F0E8),
  part(0.42, 0.2, 0.055, 0xFFE83828),
];

/// A part that stays put in a loop (a slug that does not move).
Emitter _still(double x, double len, double r, int colour) => Emitter(
  rate: 18,
  offsetX: x,
  lifeMin: 0.07,
  lifeMax: 0.07,
  speedMin: 0.01,
  speedMax: 0.01,
  direction: 0,
  sprite: SpriteShape.dot,
  stretch: (len / (2 * r) - 1) / 0.01,
  size: [Key(0, r)],
  colour: [Key(0, colour)],
);

/// A tracer round to move yourself (looping; pivot on the round).
final tracerFly = VfxEffect(
  name: 'tracer_fly',
  frames: 4,
  fps: 24,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.2,
  pivotX: 0.62,
  seed: 316,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: const [
    Emitter(
      rate: 24,
      lifeMin: 0.06,
      lifeMax: 0.06,
      speedMin: 0.01,
      speedMax: 0.01,
      direction: 0,
      offsetX: -0.3,
      sprite: SpriteShape.dot,
      stretch: 900,
      size: [Key(0, 0.034), Key(1, 0.028)],
      colour: [Key(0, 0xFFFF9020)],
    ),
    Emitter(
      rate: 24,
      lifeMin: 0.06,
      lifeMax: 0.06,
      speedMin: 0.01,
      speedMax: 0.01,
      direction: 0,
      offsetX: -0.2,
      sprite: SpriteShape.dot,
      stretch: 1100,
      size: [Key(0, 0.017)],
      colour: [Key(0, 0xFFFFF8C0)],
    ),
  ],
);

/// A cannon shell to move yourself (looping; pivot on the shell).
final cannonShellFly = VfxEffect(
  name: 'cannon_shell_fly',
  frames: 6,
  fps: 18,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.4,
  pivotX: 0.7,
  seed: 317,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: const [
    Emitter(
      rate: 40,
      offsetX: -0.22,
      lifeMin: 0.1,
      lifeMax: 0.16,
      speedMin: 3.6,
      speedMax: 4.6,
      direction: 180,
      spread: 6,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.05), Key(1, 0.1)],
      colour: [Key(0, 0xC0F0E8E0), Key(1, 0x00A0A0A8)],
    ),
    Emitter(
      rate: 30,
      offsetX: -0.14,
      lifeMin: 0.05,
      lifeMax: 0.08,
      speedMin: 1,
      speedMax: 2,
      direction: 180,
      spread: 10,
      sprite: SpriteShape.flame,
      size: [Key(0, 0.12), Key(1, 0.06)],
      colour: _hot,
    ),
    Emitter(
      rate: 18,
      lifeMin: 0.07,
      lifeMax: 0.07,
      speedMin: 0.01,
      speedMax: 0.01,
      direction: 0,
      sprite: SpriteShape.dot,
      stretch: 180,
      size: [Key(0, 0.075)],
      colour: [Key(0, 0xFF3C3430)],
    ),
    Emitter(
      rate: 18,
      lifeMin: 0.07,
      lifeMax: 0.07,
      speedMin: 0.01,
      speedMax: 0.01,
      direction: 0,
      sprite: SpriteShape.dot,
      stretch: 180,
      size: [Key(0, 0.042)],
      colour: [Key(0, 0xFFF0D8A0)],
    ),
  ],
);

/// A rocket to move yourself (looping; pivot on the rocket): the flame
/// flutters and smoke streams off behind.
final rocketFly = VfxEffect(
  name: 'rocket_fly',
  frames: 8,
  fps: 16,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.8,
  pivotX: 0.74,
  seed: 318,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: [
    const Emitter(
      rate: 34,
      offsetX: -0.5,
      lifeMin: 0.2,
      lifeMax: 0.28,
      speedMin: 2.2,
      speedMax: 3.2,
      direction: 180,
      spread: 12,
      drag: 1.5,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.05), Key(0.5, 0.12), Key(1, 0.16)],
      sizeJitter: 0.3,
      colour: [
        Key(0, 0xFFFFD070),
        Key(0.15, 0xE0F0ECE8),
        Key(0.6, 0xA0C0BCC0),
        Key(1, 0x00A0A0A8),
      ],
      spinMin: 20,
      spinMax: 60,
    ),
    const Emitter(
      rate: 40,
      offsetX: -0.3,
      lifeMin: 0.06,
      lifeMax: 0.1,
      speedMin: 1.5,
      speedMax: 3,
      direction: 180,
      spread: 18,
      sprite: SpriteShape.flame,
      size: [Key(0, 0.16), Key(1, 0.08)],
      colour: _hot,
    ),
    ..._rocket((x, len, r, c) => _still(x - 0.1, len, r, c)),
  ],
);

/// A blast standing on the ground at the pivot, [s] times the small one:
/// the flash, a fireball that turns to smoke, a shock ring, dirt thrown
/// out both ways, rocks and sparks.
VfxEffect _blast(String name, double s, int frames, int seed) {
  final v = math.sqrt(s);
  return VfxEffect(
    name: name,
    frames: frames,
    fps: 16,
    blend: BlendMode.alpha,
    dither: true,
    billboardMetres: (2.0 * s * 10).round() / 10,
    pivotY: 0.8,
    seed: seed,
    anchor: 'feet',
    emitters: [
      for (final d in [12.0, 168.0])
        Emitter(
          burst: (3 * v).round(),
          burstAt: 0.03,
          lifeMin: 0.5 * v,
          lifeMax: 0.7 * v,
          speedMin: 1.6 * s,
          speedMax: 3.4 * s,
          direction: d,
          spread: 20,
          drag: 4.5 / v,
          sprite: SpriteShape.billow,
          size: [Key(0, 0.05 * s), Key(0.5, 0.13 * s), Key(1, 0.17 * s)],
          sizeJitter: 0.3,
          colour: const [
            Key(0, 0xE0D8C0A0),
            Key(0.5, 0xA0B09878),
            Key(1, 0x00907860),
          ],
          spinMin: 15,
          spinMax: 45,
        ),
      Emitter(
        shape: EmitterShape.circle,
        radius: 0.12 * s,
        offsetY: 0.2 * s,
        burst: (9 * v).round(),
        lifeMin: 0.62 * v,
        lifeMax: 0.92 * v,
        speedMin: 0.5 * s,
        speedMax: 2.6 * s,
        direction: 90,
        spread: 110,
        gravity: 0.5,
        drag: 3.4 / v,
        sprite: SpriteShape.billow,
        size: [Key(0, 0.12 * s), Key(0.35, 0.26 * s), Key(1, 0.33 * s)],
        sizeJitter: 0.3,
        colour: const [
          Key(0, 0xFFFFF4A0),
          Key(0.14, 0xFFFFA828),
          Key(0.3, 0xFFD04818),
          Key(0.5, 0xF0503430),
          Key(0.75, 0xB0484448),
          Key(1, 0x00404048),
        ],
        spinMin: 15,
        spinMax: 45,
      ),
      Emitter(
        burst: 1,
        offsetY: 0.2 * s,
        lifeMin: 0.34,
        lifeMax: 0.34,
        sprite: SpriteShape.ring,
        size: [Key(0, 0.15 * s), Key(1, 0.74 * s)],
        colour: const [
          Key(0, 0xFFFFFFFF),
          Key(0.5, 0xC0FFE8A0),
          Key(1, 0x00FFB040),
        ],
      ),
      Emitter(
        shape: EmitterShape.circle,
        radius: 0.08 * s,
        offsetY: 0.2 * s,
        burst: (7 * v).round(),
        outward: true,
        spread: 30,
        lifeMin: 0.22,
        lifeMax: 0.36,
        speedMin: 2.2 * s,
        speedMax: 4.6 * s,
        drag: 6,
        sprite: SpriteShape.flame,
        size: [Key(0, 0.2 * s), Key(1, 0.09 * s)],
        colour: _hot,
      ),
      Emitter(
        shape: EmitterShape.ring,
        radius: 0.1 * s,
        offsetY: 0.2 * s,
        burst: 7,
        outward: true,
        lifeMin: 0.1,
        lifeMax: 0.14,
        speedMin: 1.5 * s,
        speedMax: 3 * s,
        sprite: SpriteShape.shard,
        size: [Key(0, 0.3 * s), Key(1, 0.44 * s)],
        sizeJitter: 0.35,
        colour: _flame,
      ),
      Emitter(
        burst: 1,
        offsetY: 0.2 * s,
        lifeMin: 0.12,
        lifeMax: 0.12,
        sprite: SpriteShape.star,
        size: [Key(0, 0.52 * s), Key(1, 0.66 * s)],
        colour: const [
          Key(0, 0xFFFFC030),
          Key(0.6, 0xFFFF9020),
          Key(1, 0x00F06010),
        ],
      ),
      Emitter(
        burst: 1,
        offsetY: 0.2 * s,
        lifeMin: 0.12,
        lifeMax: 0.12,
        size: [Key(0, 0.1 * s), Key(1, 0.26 * s)],
        colour: const [
          Key(0, 0xFFFFFFFF),
          Key(0.6, 0xFFFFF4B0),
          Key(1, 0x00FFD040),
        ],
      ),
      Emitter(
        burst: (5 * s).round(),
        offsetY: 0.1 * s,
        lifeMin: 0.5 * v,
        lifeMax: 0.75 * v,
        speedMin: 3.2 * v,
        speedMax: 6.2 * v,
        direction: 90,
        spread: 120,
        gravity: -10,
        sprite: SpriteShape.rock,
        size: [Key(0, 0.04 * v), Key(1, 0.034 * v)],
        sizeJitter: 0.4,
        colour: const [
          Key(0, 0xFF6A5444),
          Key(0.85, 0xFF4A3C34),
          Key(1, 0x00403430),
        ],
        spinMin: 200,
        spinMax: 500,
      ),
      Emitter(
        burst: (9 * v).round(),
        offsetY: 0.2 * s,
        lifeMin: 0.25,
        lifeMax: 0.5,
        speedMin: 3.5 * s,
        speedMax: 7 * s,
        direction: 90,
        spread: 200,
        drag: 4,
        gravity: -5,
        sprite: SpriteShape.streak,
        size: [Key(0, 0.2 * v), Key(1, 0.06 * v)],
        colour: _spark,
      ),
    ],
  );
}

/// Cannon and rocket blasts: a grenade's, a tank shell's, a big rocket's.
final blastSmall = _blast('blast_small', 1, 15, 321);
final blastMedium = _blast('blast_medium', 1.5, 17, 322);
final blastLarge = _blast('blast_large', 2.2, 20, 323);

/// A bullet on metal: a white flash, sparks spat back and
/// down, two that bounce on.
const bulletHitMetal = VfxEffect(
  name: 'bullet_hit_metal',
  frames: 9,
  fps: 24,
  blend: BlendMode.alpha,
  billboardMetres: 1.25,
  seed: 331,
  anchor: 'chest',
  emitters: [
    Emitter(
      burst: 1,
      lifeMin: 0.07,
      lifeMax: 0.07,
      size: [Key(0, 0.07), Key(1, 0.13)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00FFE890)],
    ),
    Emitter(
      burst: 1,
      lifeMin: 0.1,
      lifeMax: 0.1,
      sprite: SpriteShape.star,
      size: [Key(0, 0.2), Key(1, 0.34)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00FFD060)],
    ),
    Emitter(
      burst: 1,
      lifeMin: 0.2,
      lifeMax: 0.2,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.05), Key(1, 0.24)],
      colour: [Key(0, 0xFFFFFFE0), Key(1, 0x00FFA030)],
    ),
    Emitter(
      burst: 13,
      lifeMin: 0.16,
      lifeMax: 0.34,
      speedMin: 2.5,
      speedMax: 7,
      direction: 165,
      spread: 190,
      drag: 5,
      gravity: -7,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.22), Key(1, 0.05)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.3, 0xFFFFE060), Key(1, 0x00FF7010)],
    ),
    Emitter(
      burst: 3,
      lifeMin: 0.3,
      lifeMax: 0.37,
      speedMin: 1.5,
      speedMax: 2.6,
      direction: 120,
      spread: 90,
      gravity: -9,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03), Key(1, 0.018)],
      colour: [Key(0, 0xFFFFF0A0), Key(1, 0x40FF6010)],
      twinkle: 0.4,
      twinkleHz: 12,
    ),
  ],
);

/// A bullet in the dirt: a kick of dust up off the ground and chips.
const bulletHitEarth = VfxEffect(
  name: 'bullet_hit_earth',
  frames: 12,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.2,
  pivotY: 0.84,
  seed: 332,
  anchor: 'feet',
  emitters: [
    Emitter(
      burst: 7,
      lifeMin: 0.42,
      lifeMax: 0.58,
      speedMin: 1.2,
      speedMax: 3.4,
      direction: 100,
      spread: 56,
      gravity: -1.5,
      drag: 4,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.06), Key(0.45, 0.16), Key(1, 0.2)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xF0E8CC98), Key(0.5, 0xB0C0A070), Key(1, 0x00907850)],
      spinMin: 20,
      spinMax: 60,
    ),
    Emitter(
      burst: 7,
      lifeMin: 0.34,
      lifeMax: 0.5,
      speedMin: 2.4,
      speedMax: 4.4,
      direction: 100,
      spread: 84,
      gravity: -11,
      sprite: SpriteShape.rock,
      size: [Key(0, 0.034), Key(1, 0.026)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xFF7A5C38), Key(0.85, 0xFF5C4428), Key(1, 0x00503820)],
      spinMin: 200,
      spinMax: 500,
    ),
    Emitter(
      burst: 1,
      lifeMin: 0.06,
      lifeMax: 0.06,
      offsetY: 0.03,
      size: [Key(0, 0.08), Key(1, 0.13)],
      colour: [Key(0, 0xFFFFF8E0), Key(1, 0x00FFE0A0)],
    ),
  ],
);

/// A bullet in flesh (tintable: the blood's colour): a splat and drops
/// thrown back in an arc.
const _bulletHitFlesh = VfxEffect(
  name: 'bullet_hit_flesh',
  frames: 10,
  fps: 20,
  blend: BlendMode.alpha,
  billboardMetres: 1.1,
  seed: 333,
  anchor: 'chest',
  emitters: [
    Emitter(
      burst: 5,
      lifeMin: 0.14,
      lifeMax: 0.2,
      speedMin: 0.6,
      speedMax: 1.6,
      outward: true,
      shape: EmitterShape.circle,
      radius: 0.03,
      drag: 5,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.05), Key(1, 0.1)],
      colour: [Key(0, 0xFFC8C8C8), Key(0.6, 0xE0A0A0A0), Key(1, 0x00808080)],
    ),
    Emitter(
      burst: 10,
      lifeMin: 0.3,
      lifeMax: 0.47,
      speedMin: 1.4,
      speedMax: 3.8,
      direction: 140,
      spread: 150,
      gravity: -10,
      drag: 1,
      sprite: SpriteShape.dot,
      stretch: 0.14,
      size: [Key(0, 0.054), Key(1, 0.02)],
      sizeJitter: 0.4,
      colour: [Key(0, 0xFFFFFFFF), Key(0.7, 0xFFC0C0C0), Key(1, 0x00909090)],
    ),
    Emitter(
      burst: 1,
      lifeMin: 0.08,
      lifeMax: 0.08,
      sprite: SpriteShape.star,
      size: [Key(0, 0.16), Key(1, 0.26)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00E0E0E0)],
    ),
  ],
);

/// A bullet stopped by a shield (tintable): a hexagon plate
/// lighting up where it struck, ripples, crackles, the round thrown off.
final _bulletHitShield = VfxEffect(
  name: 'bullet_hit_shield',
  frames: 7,
  fps: 20,
  billboardMetres: 1.4,
  blend: BlendMode.alpha,
  seed: 334,
  anchor: 'chest',
  emitters: _lit([
    (
      const Emitter(
        burst: 1,
        lifeMin: 0.34,
        lifeMax: 0.34,
        sprite: SpriteShape.hex,
        size: [Key(0, 0.16), Key(0.3, 0.3), Key(1, 0.36)],
        colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xD0C0C0C0), Key(1, 0x00707070)],
      ),
      1.2,
      0,
    ),
    (
      const Emitter(
        shape: EmitterShape.ring,
        radius: 0.36,
        burst: 6,
        burstAt: 0.04,
        lifeMin: 0.2,
        lifeMax: 0.3,
        sprite: SpriteShape.hex,
        size: [Key(0, 0.1), Key(1, 0.13)],
        colour: [Key(0, 0xA0FFFFFF), Key(1, 0x00606060)],
      ),
      0,
      0,
    ),
    (
      const Emitter(
        burst: 1,
        lifeMin: 0.3,
        lifeMax: 0.3,
        sprite: SpriteShape.ring,
        size: [Key(0, 0.08), Key(1, 0.56)],
        colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00707070)],
      ),
      1.2,
      0,
    ),
    (
      const Emitter(
        burst: 1,
        lifeMin: 0.1,
        lifeMax: 0.1,
        sprite: SpriteShape.star,
        size: [Key(0, 0.22), Key(1, 0.38)],
        colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00C0C0C0)],
      ),
      1.25,
      0.5,
    ),
    (
      const Emitter(
        burst: 5,
        shape: EmitterShape.ring,
        radius: 0.14,
        outward: true,
        lifeMin: 0.12,
        lifeMax: 0.22,
        speedMin: 0.8,
        speedMax: 1.8,
        drag: 3,
        sprite: SpriteShape.zap,
        size: [Key(0, 0.1), Key(1, 0.16)],
        colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00909090)],
      ),
      0,
      0,
    ),
    (
      const Emitter(
        burst: 3,
        lifeMin: 0.16,
        lifeMax: 0.24,
        speedMin: 4,
        speedMax: 6.5,
        direction: 150,
        spread: 110,
        drag: 4,
        sprite: SpriteShape.streak,
        size: [Key(0, 0.26), Key(1, 0.06)],
        colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00A0A0A0)],
      ),
      0,
      0,
    ),
  ]),
);

/// A miss: the round whips past the head and the air curls behind it.
final bulletMiss = VfxEffect(
  name: 'bullet_miss',
  frames: 8,
  fps: 24,
  blend: BlendMode.alpha,
  billboardMetres: 1.6,
  seed: 335,
  anchor: 'head',
  aimDegrees: 0,
  emitters: [
    for (final (rad, c) in [(0.03, 0xFFFF9020), (0.015, 0xFFFFF8C0)])
      Emitter(
        burst: 1,
        offsetX: -0.6,
        offsetY: 0.1,
        lifeMin: 0.084,
        lifeMax: 0.084,
        speedMin: 16,
        speedMax: 16,
        direction: 0,
        sprite: SpriteShape.dot,
        stretch: 0.5,
        size: [Key(0, rad)],
        colour: [Key(0, c)],
      ),
    const Emitter(
      shape: EmitterShape.box,
      width: 1.0,
      height: 0.02,
      offsetY: 0.1,
      burst: 5,
      burstAt: 0.04,
      lifeMin: 0.16,
      lifeMax: 0.26,
      speedMin: 1.5,
      speedMax: 3.5,
      direction: 0,
      drag: 3,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.34), Key(1, 0.14)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xC0E0F0FF), Key(1, 0x00C0D8F0)],
    ),
    const Emitter(
      shape: EmitterShape.box,
      width: 0.7,
      height: 0.02,
      offsetY: 0.1,
      burst: 3,
      burstAt: 0.05,
      lifeMin: 0.2,
      lifeMax: 0.28,
      speedMin: 0.8,
      speedMax: 1.6,
      direction: 0,
      spread: 30,
      drag: 3,
      sprite: SpriteShape.crest,
      size: [Key(0, 0.07), Key(0.5, 0.12), Key(1, 0.1)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xD0E0F0FF), Key(1, 0x00C0D8F0)],
    ),
  ],
);

/// A gun charging up (looping, tintable): motes drawn in to
/// the muzzle, rings closing on it, a core that throbs.
final _gunCharge = VfxEffect(
  name: 'gun_charge',
  frames: 12,
  fps: 16,
  loop: true,
  billboardMetres: 1.2,
  blend: BlendMode.alpha,
  seed: 336,
  anchor: 'hand',
  emitters: _lit([
    (
      const Emitter(
        rate: 4,
        lifeMin: 0.4,
        lifeMax: 0.4,
        sprite: SpriteShape.ring,
        size: [Key(0, 0.44), Key(1, 0.06)],
        colour: [Key(0, 0x00808080), Key(0.5, 0xB0C0C0C0), Key(1, 0xFFFFFFFF)],
      ),
      0,
      0,
    ),
    (
      const Emitter(
        shape: EmitterShape.ring,
        radius: 0.46,
        rate: 30,
        outward: true,
        lifeMin: 0.3,
        lifeMax: 0.4,
        speedMin: -1.5,
        speedMax: -1.1,
        sprite: SpriteShape.dot,
        size: [Key(0, 0.016), Key(1, 0.034)],
        colour: [Key(0, 0x00808080), Key(0.3, 0xFFC0C0C0), Key(1, 0xFFFFFFFF)],
        trail: 3,
        trailGap: 0.03,
      ),
      0,
      0,
    ),
    (
      const Emitter(
        rate: 16,
        lifeMin: 0.12,
        lifeMax: 0.16,
        size: [Key(0, 0.05), Key(1, 0.1)],
        colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00909090)],
      ),
      1.6,
      0.5,
    ),
    (
      const Emitter(
        rate: 8,
        lifeMin: 0.12,
        lifeMax: 0.12,
        sprite: SpriteShape.star,
        size: [Key(0, 0.12), Key(0.5, 0.26), Key(1, 0.1)],
        colour: [Key(0, 0xFFFFFFFF), Key(1, 0x40C0C0C0)],
        spinMin: 60,
        spinMax: 120,
      ),
      0,
      0.5,
    ),
  ]),
);

/// A reload snapping home: a glint off the gun, a ring and click ticks.
const reloadGlint = VfxEffect(
  name: 'reload_glint',
  frames: 6,
  fps: 20,
  blend: BlendMode.alpha,
  billboardMetres: 1.0,
  seed: 337,
  anchor: 'hand',
  emitters: [
    Emitter(
      burst: 1,
      lifeMin: 0.3,
      lifeMax: 0.3,
      sprite: SpriteShape.star,
      size: [Key(0, 0.06), Key(0.3, 0.3), Key(1, 0.04)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.6, 0xFFE8F4FF), Key(1, 0x60A0C8FF)],
      spinMin: 60,
      spinMax: 60,
    ),
    Emitter(
      burst: 1,
      lifeMin: 0.24,
      lifeMax: 0.24,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.05), Key(1, 0.3)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x0080B0FF)],
    ),
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.2,
      burst: 6,
      burstAt: 0.05,
      outward: true,
      lifeMin: 0.14,
      lifeMax: 0.2,
      speedMin: 0.8,
      speedMax: 1.2,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.12), Key(1, 0.05)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00C0D8FF)],
    ),
  ],
);

/// How far [strafeBurst] rakes from its pivot.
const strafeReach = 4.5;

/// A burst raked across a whole row of targets: rounds slanting in and a
/// line of hits (flash, sparks, a kick of dust) walking from the pivot
/// along the aim to `reachMetres`, the last landing at `travelSeconds`.
final strafeBurst = VfxEffect(
  name: 'strafe_burst',
  frames: 14,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: _shotBoard(strafeReach),
  pivotX: 0.06,
  pivotY: 0.6,
  seed: 338,
  aimDegrees: 0,
  anchor: 'chest',
  reachMetres: strafeReach,
  travelSeconds: 0.42,
  emitters: [for (var i = 0; i < 8; i++) ..._strafeHit(i)],
);

List<Emitter> _strafeHit(int i) {
  final at = i * 0.06;
  final x = 0.15 + i * (strafeReach - 0.15) / 7;
  final y = const [0.0, 0.1, -0.08, 0.05, -0.12, 0.08, -0.03, 0.06][i];
  const lead = 0.05, speed = 22.0, slope = -20.0;
  final c = math.cos(slope * math.pi / 180),
      s = math.sin(slope * math.pi / 180);
  return [
    if (at >= lead)
      Emitter(
        burst: 1,
        burstAt: at - lead,
        offsetX: x - c * speed * lead,
        offsetY: y - s * speed * lead,
        lifeMin: lead,
        lifeMax: lead,
        speedMin: speed,
        speedMax: speed,
        direction: slope,
        sprite: SpriteShape.dot,
        stretch: 0.5,
        size: const [Key(0, 0.045)],
        colour: const [Key(0, 0xFFFFE880)],
      ),
    Emitter(
      burst: 4,
      burstAt: at,
      offsetX: x,
      offsetY: y,
      lifeMin: 0.3,
      lifeMax: 0.42,
      speedMin: 0.5,
      speedMax: 1.5,
      direction: 110,
      spread: 90,
      drag: 3,
      sprite: SpriteShape.billow,
      size: const [Key(0, 0.1), Key(0.5, 0.22), Key(1, 0.28)],
      sizeJitter: 0.3,
      colour: const [
        Key(0, 0xE0E8D8C0),
        Key(0.5, 0xA0B8A890),
        Key(1, 0x00908070),
      ],
      spinMin: 20,
      spinMax: 60,
    ),
    Emitter(
      burst: 5,
      burstAt: at,
      offsetX: x,
      offsetY: y,
      lifeMin: 0.14,
      lifeMax: 0.26,
      speedMin: 4,
      speedMax: 8,
      direction: 150,
      spread: 170,
      drag: 5,
      gravity: -7,
      sprite: SpriteShape.streak,
      size: const [Key(0, 0.4), Key(1, 0.1)],
      colour: _spark,
    ),
    Emitter(
      burst: 1,
      burstAt: at,
      offsetX: x,
      offsetY: y,
      lifeMin: 0.09,
      lifeMax: 0.09,
      sprite: SpriteShape.star,
      size: const [Key(0, 0.36), Key(1, 0.6)],
      colour: const [Key(0, 0xFFFFFFFF), Key(1, 0x00FFD860)],
    ),
    Emitter(
      burst: 1,
      burstAt: at,
      offsetX: x,
      offsetY: y,
      lifeMin: 0.07,
      lifeMax: 0.07,
      size: const [Key(0, 0.2), Key(1, 0.34)],
      colour: const [Key(0, 0xFFFFFFFF), Key(1, 0x00FFF0A0)],
    ),
  ];
}

// The tintable ones, in the colour they are made in.
final muzzleFlashEnergy = _muzzleFlashEnergy.withTint(shootingTints['teal']!);
final energyBoltShot = _energyBoltShot.withTint(shootingTints['teal']!);
final bulletHitFlesh = _bulletHitFlesh.withTint(shootingTints['red']!);
final bulletHitShield = _bulletHitShield.withTint(shootingTints['blue']!);
final gunCharge = _gunCharge.withTint(shootingTints['gold']!);

/// The shooting effects that can be recoloured with [shootingTints].
final shootingTintable = {
  muzzleFlashEnergy.name,
  energyBoltShot.name,
  bulletHitFlesh.name,
  bulletHitShield.name,
  gunCharge.name,
};

/// Every shooting effect, in display order.
final shootingEffects = [
  muzzleFlashSmall,
  muzzleFlashRapid,
  muzzleFlashShotgun,
  muzzleFlashCannon,
  muzzleFlashEnergy,
  tracerShot,
  tracerBurst,
  cannonShell,
  rocketShot,
  energyBoltShot,
  tracerFly,
  cannonShellFly,
  rocketFly,
  blastSmall,
  blastMedium,
  blastLarge,
  bulletHitMetal,
  bulletHitEarth,
  bulletHitFlesh,
  bulletHitShield,
  bulletMiss,
  gunCharge,
  reloadGlint,
  strafeBurst,
];

/// Every tintable shooting effect in each of [shootingTints] (preview
/// rows and the tinted exports).
List<VfxEffect> shootingVariants() => [
  for (final fx in shootingEffects)
    if (shootingTintable.contains(fx.name))
      for (final e in shootingTints.entries)
        fx.withTint(e.value, suffix: e.key),
];

/// The frame size (pixels, square) a shooting effect is exported at:
/// about 40 pixels a metre, in steps of 32, from 64 up to 192, so a
/// pistol flash and a big blast on screen together have pixels of much
/// the same size.
int shootingFrame(VfxEffect fx) =>
    ((fx.billboardMetres * 40 / 32).ceil() * 32).clamp(64, 192);

/// Whether [fx] is a shooting effect or a tinted version of one.
bool isShooting(VfxEffect fx) => shootingEffects.any(
  (e) => fx.name == e.name || fx.name.startsWith('${e.name}_'),
);
