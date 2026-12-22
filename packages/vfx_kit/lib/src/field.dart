// Field effects (MASTER_LIST step 18): weather that covers an area (rain,
// snow: tiles, [VfxEffect.tile]), a looping glint for treasure, and
// tintable exit markers. Every one loops without a seam and has a voxel
// version (voxel.dart, [fieldVoxelEffects]). The save-point glow is
// batch3's [savePointGlow].
import 'batch3.dart' show savePointGlow;
import 'effect.dart';
import 'magic.dart' show magicTints;

/// Rain over an area: one 2 m tile of it, from the ground up. Lay frames
/// side by side and stack them (or tile the voxel cube) to cover any
/// area; tilt it for slanting rain. Alpha blended, so it shows on light
/// and dark scenes.
const rain = VfxEffect(
  name: 'rain',
  frames: 16,
  fps: 24,
  loop: true,
  tile: true,
  blend: BlendMode.alpha,
  billboardMetres: 2.0,
  pivotY: 1.0,
  anchor: 'feet',
  pixelScale: 1,
  seed: 181,
  emitters: [
    // Far drops: shorter, fainter, slower.
    Emitter(
      shape: EmitterShape.box,
      width: 2.0,
      height: 2.0,
      offsetY: 1.0,
      rate: 30,
      direction: 270,
      speedMin: 6,
      speedMax: 6,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.22)],
      sizeJitter: 0.5,
      colour: [Key(0, 0x907CA4E0)],
    ),
    // Near drops.
    Emitter(
      shape: EmitterShape.box,
      width: 2.0,
      height: 2.0,
      offsetY: 1.0,
      rate: 21,
      direction: 270,
      speedMin: 9,
      speedMax: 9,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.4)],
      sizeJitter: 0.5,
      colour: [Key(0, 0xE0C8E0FF)],
    ),
  ],
);

/// Splash ticks for under [rain]: one 2 m strip of ground (pivot on the
/// ground line). Lay it once at ground level, side by side (in voxels also
/// one behind another) under the rain; same loop length as [rain], so the
/// two stay in step.
const rainSplashes = VfxEffect(
  name: 'rain_splashes',
  frames: 16,
  fps: 24,
  loop: true,
  tile: true,
  strip: true,
  blend: BlendMode.alpha,
  billboardMetres: 2.0,
  pivotY: 0.9,
  pixelScale: 1,
  anchor: 'feet',
  seed: 187,
  emitters: [
    // Droplets kicked up and falling back.
    Emitter(
      shape: EmitterShape.box,
      width: 2.0,
      rate: 60,
      lifeMin: 0.14,
      lifeMax: 0.2,
      speedMin: 1.0,
      speedMax: 1.5,
      direction: 90,
      spread: 70,
      gravity: -9,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.07), Key(1, 0.04)],
      colour: [Key(0, 0xF0D8ECFF), Key(1, 0x80A0C4F0)],
    ),
    // The flat flick where a drop lands.
    Emitter(
      shape: EmitterShape.box,
      width: 2.0,
      rate: 30,
      lifeMin: 0.08,
      lifeMax: 0.12,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.02)],
      colour: [Key(0, 0xE0E8F4FF), Key(1, 0x40A0C4F0)],
    ),
  ],
);

/// Snow over an area: one 2 m tile of it, from the ground up, flakes
/// drifting from side to side as they fall. Tiles like [rain].
const snow = VfxEffect(
  name: 'snow',
  frames: 48,
  fps: 12,
  loop: true,
  tile: true,
  blend: BlendMode.alpha,
  billboardMetres: 2.0,
  pivotY: 1.0,
  anchor: 'feet',
  seed: 182,
  emitters: [
    // Far flakes: small, dim, slow.
    Emitter(
      shape: EmitterShape.box,
      width: 2.0,
      height: 2.0,
      offsetY: 1.0,
      rate: 7,
      direction: 270,
      speedMin: 0.5,
      speedMax: 0.5,
      curl: 0.05,
      curlHz: 0.25,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.03)],
      colour: [Key(0, 0xB0D4DEEE)],
    ),
    // Near flakes.
    Emitter(
      shape: EmitterShape.box,
      width: 2.0,
      height: 2.0,
      offsetY: 1.0,
      rate: 4,
      direction: 270,
      speedMin: 1.0,
      speedMax: 1.0,
      curl: 0.09,
      curlHz: 0.5,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.07)],
      colour: [Key(0, 0xF8FFFFFF)],
    ),
  ],
);

/// A looping idle glint on treasure (a chest, an item on the ground):
/// small gold stars wink on and off over it and a few motes rise. Pivot
/// on the ground under the item. Not [chestOpenSparkle], which plays once
/// as a lid opens.
const treasureSparkle = VfxEffect(
  name: 'treasure_sparkle',
  frames: 16,
  fps: 12,
  loop: true,
  billboardMetres: 1.0,
  pivotY: 0.8,
  anchor: 'feet',
  seed: 183,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 0.5,
      height: 0.3,
      offsetY: 0.28,
      rate: 3.8,
      lifeMin: 0.45,
      lifeMax: 0.55,
      sprite: SpriteShape.star,
      size: [Key(0, 0.0), Key(0.35, 0.13), Key(1, 0.0)],
      sizeJitter: 0.35,
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFFFF0A0), Key(1, 0x80FFC040)],
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.45,
      offsetY: 0.1,
      rate: 4.5,
      lifeMin: 0.8,
      lifeMax: 1.1,
      speedMin: 0.15,
      speedMax: 0.3,
      direction: 90,
      spread: 10,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.02)],
      colour: [Key(0, 0x00FFE890), Key(0.3, 0xC0FFE070), Key(1, 0x00FFB030)],
    ),
  ],
);

/// The colour the exit markers are made in (white with a tint, like the
/// tintable magic; the Effects screen offers [magicTints]).
const exitTint = 0xFF30E0FF;

/// Three arrows gliding one after another toward an exit, along the
/// ground (aimDegrees 0: they point right in the sheet, along +x in
/// voxels, where they lie flat). Pivot at the arrows' middle, on the
/// ground.
final exitArrows = VfxEffect(
  name: 'exit_arrows',
  frames: 12,
  fps: 12,
  loop: true,
  billboardMetres: 1.4,
  pivotY: 0.5,
  aimDegrees: 0,
  anchor: 'feet',
  seed: 184,
  emitters: [
    for (final at in [0.0, 1 / 3, 2 / 3])
      Emitter(
        burst: 1,
        burstAt: at,
        offsetX: -0.5,
        lifeMin: 1.0,
        lifeMax: 1.0,
        speedMin: 1.1,
        speedMax: 1.1,
        direction: 0,
        sprite: SpriteShape.bigArrow,
        size: [Key(0, 0.17)],
        colour: [
          Key(0, 0x00FFFFFF),
          Key(0.25, 0xFFFFFFFF),
          Key(0.7, 0xFFE8E8E8),
          Key(1, 0x00C8C8C8),
        ],
      ),
  ],
).withTint(exitTint);

/// A shaft of light over an exit spot: a bright core with softer light
/// round it and motes rising inside. Pivot at its base.
final exitColumn = const VfxEffect(
  name: 'exit_column',
  frames: 16,
  fps: 12,
  loop: true,
  billboardMetres: 2.0,
  pivotY: 0.9,
  anchor: 'feet',
  seed: 185,
  emitters: [
    // Soft edge.
    Emitter(
      shape: EmitterShape.box,
      width: 0.34,
      rate: 40,
      lifeMin: 0.7,
      lifeMax: 0.9,
      speedMin: 1.2,
      speedMax: 1.4,
      direction: 90,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.4)],
      colour: [Key(0, 0x30FFFFFF), Key(0.6, 0x28D0D0D0), Key(1, 0x00A0A0A0)],
    ),
    // Core.
    Emitter(
      shape: EmitterShape.box,
      width: 0.1,
      rate: 30,
      lifeMin: 0.7,
      lifeMax: 0.9,
      speedMin: 1.2,
      speedMax: 1.4,
      direction: 90,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.45)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.6, 0xC0F0F0F0), Key(1, 0x00C0C0C0)],
    ),
    // Motes rising inside, spread up the shaft.
    Emitter(
      shape: EmitterShape.box,
      width: 0.22,
      height: 1.2,
      offsetY: 0.7,
      rate: 6,
      lifeMin: 0.8,
      lifeMax: 1.0,
      speedMin: 0.25,
      speedMax: 0.4,
      direction: 90,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.02)],
      colour: [Key(0, 0x00FFFFFF), Key(0.3, 0xFFFFFFFF), Key(1, 0x00C0C0C0)],
    ),
  ],
).withTint(exitTint);

/// A low curtain of rising motes along the edge of an area (2 m of it, in
/// the picture's plane; set copies side by side along a longer edge).
/// Pivot on the ground at its middle.
final exitEdge = const VfxEffect(
  name: 'exit_edge',
  frames: 16,
  fps: 12,
  loop: true,
  billboardMetres: 2.0,
  pivotY: 0.8,
  anchor: 'feet',
  seed: 186,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 1.9,
      rate: 50,
      lifeMin: 0.8,
      lifeMax: 1.2,
      speedMin: 0.35,
      speedMax: 0.7,
      direction: 90,
      spread: 6,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.035), Key(1, 0.02)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xB0E0E0E0), Key(1, 0x00A0A0A0)],
    ),
    Emitter(
      shape: EmitterShape.box,
      width: 1.9,
      rate: 16,
      lifeMin: 0.5,
      lifeMax: 0.7,
      speedMin: 0.6,
      speedMax: 0.9,
      direction: 90,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.18), Key(1, 0.08)],
      colour: [Key(0, 0xA0FFFFFF), Key(1, 0x00B0B0B0)],
    ),
  ],
).withTint(exitTint);

/// The exit markers that can be recoloured with [magicTints].
final fieldTintable = {exitArrows.name, exitColumn.name, exitEdge.name};

/// The new field effects, in display order (the library holds them).
final fieldEffects = [
  rain,
  rainSplashes,
  snow,
  treasureSparkle,
  exitArrows,
  exitColumn,
  exitEdge,
];

/// Step 18's field effects, each with a voxel version: the ones above
/// and the save-point glow.
final fieldVoxelEffects = [
  rain,
  rainSplashes,
  snow,
  savePointGlow,
  treasureSparkle,
  exitArrows,
  exitColumn,
  exitEdge,
];
