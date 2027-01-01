import 'realistic/low_parts.dart';
import 'face_parts.dart';
import 'hair_paint.dart';
import 'fit.dart';
import 'hair.dart';
import 'paint.dart';
import 'parts.dart';
import 'presets.dart';
import 'spec.dart';
import 'wardrobe/capes.dart';
import 'wardrobe/gloves.dart';
import 'wardrobe/bags.dart';
import 'wardrobe/earrings.dart';
import 'wardrobe/clips.dart';
import 'wardrobe/wrists.dart';
import 'wardrobe/face_mask.dart';
import 'wardrobe/glasses.dart';
import 'wardrobe/necklaces.dart';
import 'wardrobe/wardrobe.dart';
import 'wardrobe/underclothes.dart' show bareParts;

TopFit _top(FacetSpec s) => (torso: s.torso, arm: s.arm);

ShoeFit _shoe(FacetSpec s) =>
    (len: s.footLen, width: s.footW, sole: s.soleH, height: s.shoeH);

/// The shoes [measured] wears cut for any other body: as long and wide as
/// its feet, the sole as thick for the foot's length, and the collar as
/// far up its shin from the ankle as on the body they were measured on.
ShoeFit Function(BodyForm f) _shoeFrom(FacetSpec measured) => (f) {
  final m = measured, b = f.base;
  return (
    len: b.footLen,
    width: b.footW,
    sole: m.soleH * b.footLen / m.footLen,
    height:
        b.ankleY +
        (m.shoeH - m.ankleY) * (b.kneeY - b.ankleY) / (m.kneeY - m.ankleY),
  );
};

/// The parts the base set is made of. The tops and bottoms were measured
/// on one body type and fit that one; the shoes were too, and are cut for
/// the other bodies' feet; hair and eyes fit every head. To add a part: define
/// it (in a file of its own) and put it in this list.
final List<FacetPart> builtinParts = [
  // Body types.
  BodyPart(id: 'slim', label: 'Small frame', base: juno, form: slimForm),
  BodyPart(id: 'lean', label: 'Large frame', base: kei, form: leanForm),
  BodyPart(id: 'kid', label: 'Mini frame', base: bo, form: kidForm),
  // Eyes.
  const EyePart(id: 'tall', label: 'Tall, bright', style: EyeStyle.tall),
  const EyePart(id: 'sharp', label: 'Sharp', style: EyeStyle.sharp),
  const EyePart(id: 'round', label: 'Round', style: EyeStyle.round),
  ...faceEyeParts,
  noEyes,
  // Hair.
  const HairPart(
    id: 'bob',
    label: 'Bob',
    style: HairStyle.bob,
    build: buildBobHair,
    hairline: 0.78,
    fringeShadow: 0.615,
    sideHair: 0.1,
    sidePaint: false,
  ),
  const HairPart(
    id: 'spikes',
    label: 'Swept spikes',
    style: HairStyle.spikes,
    build: buildSpikesHair,
    hairline: 0.82,
    fringeShadow: 0.66,
    sideHair: 0.46,
  ),
  const HairPart(
    id: 'bucketHat',
    label: 'Tufts under a bucket hat',
    style: HairStyle.bucketHat,
    build: buildHatHair,
    hairline: 0.78,
    fringeShadow: 0.6,
    sideHair: 0.4,
    paintExtra: paintBucketHat,
    channels: [ColorChannel.hair, ColorChannel.accent],
  ),
  // The hair library.
  const HairPart(
    id: 'mane80s',
    label: 'Big teased mane',
    build: buildManeHair,
    // (The under side closing its edge to the head costs a few more.)
    triangles: 256,
    hairline: 0.8,
    fringeShadow: 0.62,
    sideHair: 0.1,
    sidePaint: false,
  ),
  const HairPart(
    id: 'bluntBob',
    label: 'Blunt bob, heavy fringe',
    build: buildBluntBobHair,
    hairline: 0.8,
    fringeShadow: 0.56,
    sideHair: 0.1,
    sidePaint: false,
  ),
  const HairPart(
    id: 'himeCut',
    label: 'Long hime cut',
    build: buildHimeHair,
    hairline: 0.8,
    fringeShadow: 0.56,
    sideHair: 0.1,
    sidePaint: false,
  ),
  const HairPart(
    id: 'heroSpikes',
    label: 'Spiky hero cut',
    build: buildHeroHair,
    hairline: 0.82,
    fringeShadow: 0.64,
    sideHair: 0.46,
  ),
  const HairPart(
    id: 'wavyMane',
    label: 'Long wavy mane',
    build: buildWavyHair,
    hairline: 0.8,
    fringeShadow: 0.6,
    sideHair: 0.1,
    sidePaint: false,
  ),
  const HairPart(
    id: 'tomboyCrop',
    label: 'Tomboy crop',
    build: buildCropHair,
    hairline: 0.82,
    fringeShadow: 0.7,
    sideHair: 0.46,
  ),
  const HairPart(
    id: 'mullet',
    label: 'Mullet',
    build: buildMulletHair,
    hairline: 0.82,
    fringeShadow: 0.64,
    sideHair: 0.46,
  ),
  const HairPart(
    id: 'highPonytail',
    label: 'High ponytail',
    build: buildPonytailHair,
    hairline: 0.8,
    fringeShadow: 0.66,
    sideHair: 0.46,
  ),
  const HairPart(
    id: 'pompadour',
    label: 'Pompadour',
    build: buildPompadourHair,
    hairline: 0.84,
    fringeShadow: 0.76,
    sideHair: 0.46,
  ),
  const HairPart(
    id: 'afro',
    label: 'Round afro',
    build: buildAfroHair,
    paintHair: paintCoilHair,
    hairline: 0.8,
    fringeShadow: 0.68,
    sideHair: 0.1,
    sidePaint: false,
  ),
  const HairPart(
    id: 'buzzCut',
    label: 'Buzz cut',
    build: buildBuzzHair,
    paintHair: paintStubbleHair,
    // (Nothing of it on the face's own picture: the stubble is the cap.)
    hairline: 1.1,
    fringeShadow: 1.1,
    sideHair: 0.46,
    sideCut: 'fade',
  ),
  const HairPart(
    id: 'slickedBack',
    label: 'Slicked back',
    build: buildSlickHair,
    hairline: 0.86,
    fringeShadow: 0.82,
    sideHair: 0.46,
  ),
  const HairPart(
    id: 'locsLong',
    label: 'Long locs',
    build: buildLongLocsHair,
    // (The locks by the face reach up to the hairline.)
    triangles: 256,
    movers: longLocMovers,
    paintHair: paintLocHair,
    hairline: 0.8,
    fringeShadow: 0.74,
    sideHair: 0.1,
    sidePaint: false,
  ),
  const HairPart(
    id: 'locsShort',
    label: 'Short locs',
    build: buildShortLocsHair,
    paintHair: paintLocHair,
    hairline: 0.8,
    fringeShadow: 0.66,
    sideHair: 0.26,
    sidePaint: false,
  ),
  const HairPart(
    id: 'locsGoddess',
    label: 'Goddess locs, curly ends',
    build: buildGoddessLocsHair,
    movers: goddessLocMovers,
    paintHair: paintGoddessLocHair,
    hairline: 0.8,
    fringeShadow: 0.76,
    sideHair: 0.1,
    sidePaint: false,
  ),
  const HairPart(
    id: 'locsHighTop',
    label: 'Loc high-top on a fade',
    build: buildLocTopHair,
    paintHair: paintLocHair,
    hairline: 0.83,
    fringeShadow: 0.74,
    sideHair: 0.46,
    sideCut: 'fade',
  ),
  const HairPart(
    id: 'waves360',
    label: '360 waves',
    build: buildWavesHair,
    paintHair: paintWaveHair,
    hairline: 1.1,
    fringeShadow: 1.1,
    sideHair: 0.46,
    sideCut: 'fade',
  ),
  const HairPart(
    id: 'flatTop',
    label: 'Flat top on a fade',
    build: buildFlatTopHair,
    paintHair: paintNapHair,
    hairline: 0.84,
    fringeShadow: 0.8,
    sideHair: 0.46,
    sideCut: 'fade',
  ),
  const HairPart(
    id: 'spongeHighTop',
    label: 'High-top fade, sponge curls',
    build: buildSpongeTopHair,
    paintHair: paintSpongeHair,
    hairline: 0.84,
    fringeShadow: 0.78,
    sideHair: 0.46,
    sideCut: 'fade',
    channels: [ColorChannel.hair, ColorChannel.hairRoots],
    colorways: [
      Colorway('Blonde top', {
        ColorChannel.hair: 0xFFE0A84A,
        ColorChannel.hairRoots: 0xFF2A2226,
      }),
    ],
  ),
  const HairPart(
    id: 'twa',
    label: 'TWA (short afro)',
    build: buildTwaHair,
    paintHair: paintCoilHair,
    hairline: 0.82,
    fringeShadow: 0.76,
    sideHair: 0.3,
    sidePaint: false,
  ),
  const HairPart(
    id: 'cornrows',
    label: 'Cornrows, straight back',
    build: buildCornrowsHair,
    paintHair: paintCornrowHair,
    hairline: 0.84,
    fringeShadow: 0.84,
    sideHair: 0.46,
    sideCut: 'bare',
  ),
  const HairPart(
    id: 'cornrowsZigzag',
    label: 'Cornrows, zigzag partings',
    build: buildZigzagRowsHair,
    paintHair: paintZigzagRowHair,
    hairline: 0.84,
    fringeShadow: 0.84,
    sideHair: 0.46,
    sideCut: 'bare',
  ),
  const HairPart(
    id: 'boxBraids',
    label: 'Box braids',
    build: buildBoxBraidsHair,
    // (The locks by the face reach up to the hairline.)
    triangles: 256,
    movers: boxBraidMovers,
    paintHair: paintBoxBraidHair,
    hairline: 0.8,
    fringeShadow: 0.76,
    sideHair: 0.1,
    sidePaint: false,
  ),
  const HairPart(
    id: 'twistsFade',
    label: 'Two-strand twists on a fade',
    build: buildTwistFadeHair,
    paintHair: paintTwistHair,
    hairline: 0.84,
    fringeShadow: 0.74,
    sideHair: 0.46,
    sideCut: 'fade',
  ),
  const HairPart(
    id: 'twistsSpiky',
    label: 'Free-form spiky twists',
    build: buildSpikyTwistsHair,
    paintHair: paintTwistHair,
    hairline: 0.82,
    fringeShadow: 0.78,
    sideHair: 0.46,
  ),
  const HairPart(
    id: 'curtains90s',
    label: '90s curtains',
    build: buildCurtainsHair,
    hairline: 0.84,
    fringeShadow: 0.7,
    sideHair: 0.46,
    colorways: [
      Colorway('Frosted', {
        ColorChannel.hair: 0xFFF0DC9A,
        ColorChannel.hairRoots: 0xFF5A3A24,
      }),
      Colorway('Blue raspberry', {
        ColorChannel.hair: 0xFF3C8CF0,
        ColorChannel.hairLight: 0xFFB8F0FF,
      }),
      Colorway('Chestnut', {ColorChannel.hair: 0xFF7A4A2C}),
    ],
  ),
  const HairPart(
    id: 'manBun',
    label: 'Man bun',
    build: buildManBunHair,
    hairline: 0.86,
    fringeShadow: 0.84,
    sideHair: 0.46,
  ),
  const HairPart(
    id: 'shaggySurfer',
    label: 'Shaggy surfer mop',
    build: buildSurferHair,
    hairline: 0.82,
    fringeShadow: 0.64,
    sideHair: 0.12,
    sidePaint: false,
    colorways: [
      Colorway('Sun-bleached', {
        ColorChannel.hair: 0xFFEED27A,
        ColorChannel.hairLight: 0xFFFFF6C8,
      }),
      Colorway('Seaweed', {
        ColorChannel.hair: 0xFF3CB48C,
        ColorChannel.hairLight: 0xFFD8FF9C,
      }),
      Colorway('Lifeguard red', {
        ColorChannel.hair: 0xFFE8442C,
        ColorChannel.hairLight: 0xFFFFC04A,
      }),
    ],
  ),
  const HairPart(
    id: 'emoFringe',
    label: 'Emo side fringe',
    build: buildEmoHair,
    hairline: 0.82,
    fringeShadow: 0.6,
    sideHair: 0.16,
    sidePaint: false,
    colorways: [
      Colorway('Black, pink shine', {
        ColorChannel.hair: 0xFF1E1A24,
        ColorChannel.hairLight: 0xFFFF5CA8,
      }),
      Colorway('Black, acid shine', {
        ColorChannel.hair: 0xFF1E1A24,
        ColorChannel.hairLight: 0xFFB8F03C,
      }),
      Colorway('Blood orange', {
        ColorChannel.hair: 0xFFD8341C,
        ColorChannel.hairLight: 0xFFFFB04A,
      }),
      Colorway('Bleached', {ColorChannel.hair: 0xFFF4E6B0}),
    ],
  ),
  const HairPart(
    id: 'mohawk',
    label: 'Mohawk',
    build: buildMohawkHair,
    hairline: 1.1,
    fringeShadow: 1.1,
    sideHair: 1.1,
    sideCut: 'fade',
    channels: [ColorChannel.hair, ColorChannel.hairRoots],
    colorways: [
      Colorway('Slime green', {
        ColorChannel.hair: 0xFF8CE02C,
        ColorChannel.hairLight: 0xFFF2FF8A,
        ColorChannel.hairRoots: 0xFF2A2226,
      }),
      Colorway('Hot pink', {
        ColorChannel.hair: 0xFFFF3C96,
        ColorChannel.hairRoots: 0xFF2A2226,
      }),
      Colorway('Jet black', {ColorChannel.hair: 0xFF2A2226}),
    ],
  ),
  const HairPart(
    id: 'libertySpikes',
    label: 'Liberty spikes',
    build: buildLibertySpikesHair,
    hairline: 1.1,
    fringeShadow: 1.1,
    sideHair: 1.1,
    sideCut: 'fade',
    channels: [ColorChannel.hair, ColorChannel.hairRoots],
    colorways: [
      Colorway('Arcade blue', {
        ColorChannel.hair: 0xFF2E6CF0,
        ColorChannel.hairLight: 0xFF9CE8FF,
        ColorChannel.hairRoots: 0xFF2A2226,
      }),
      Colorway('Traffic cone', {
        ColorChannel.hair: 0xFFFF7A1C,
        ColorChannel.hairRoots: 0xFF40281C,
      }),
      Colorway('Grape soda', {
        ColorChannel.hair: 0xFF7A3CD8,
        ColorChannel.hairLight: 0xFFFF9CF0,
        ColorChannel.hairRoots: 0xFF2A2226,
      }),
    ],
  ),
  const HairPart(
    id: 'baldShadow',
    label: 'Bald, with a shadow',
    build: buildBaldHair,
    paintHair: paintShadowHair,
    hairline: 1.1,
    fringeShadow: 1.1,
    sideHair: 1.1,
    sideCut: 'shadow',
  ),
  const HairPart(
    id: 'mopTop',
    label: 'Mop over the eyes',
    build: buildMopHair,
    hairline: 0.6,
    fringeShadow: 0.36,
    sideHair: 0.16,
    sidePaint: false,
    colorways: [
      Colorway('Mushroom', {ColorChannel.hair: 0xFF8A6A4A}),
      Colorway('Lime sherbet', {
        ColorChannel.hair: 0xFFC8F04A,
        ColorChannel.hairLight: 0xFFFFFFC0,
      }),
      Colorway('Midnight violet', {
        ColorChannel.hair: 0xFF3A2470,
        ColorChannel.hairLight: 0xFFFF7CE0,
      }),
    ],
  ),
  const HairPart(
    id: 'victoryRolls',
    label: '40s victory rolls',
    build: buildVictoryRollsHair,
    hairline: 0.84,
    fringeShadow: 0.82,
    sideHair: 0.1,
    sidePaint: false,
    colorways: [
      Colorway('Pin-up red', {ColorChannel.hair: 0xFFC0281C}),
      Colorway('Atomic teal', {
        ColorChannel.hair: 0xFF1CA8A0,
        ColorChannel.hairLight: 0xFFFFE89C,
      }),
      Colorway('Jet black', {ColorChannel.hair: 0xFF2A2226}),
    ],
  ),
  const HairPart(
    id: 'ponytailXL',
    label: 'XL high ponytail',
    build: buildXlPonytailHair,
    hairline: 0.8,
    fringeShadow: 0.64,
    sideHair: 0.46,
    colorways: [
      Colorway('Cotton candy', {
        ColorChannel.hair: 0xFFFF9CD0,
        ColorChannel.hairLight: 0xFF9CE8FF,
      }),
      Colorway('Solar gold', {
        ColorChannel.hair: 0xFFF2B01C,
        ColorChannel.hairLight: 0xFFFFF4A0,
      }),
      Colorway('Espresso', {ColorChannel.hair: 0xFF40281C}),
    ],
  ),
  const HairPart(
    id: 'steppedBlocks',
    label: 'Blocky stepped hair',
    build: buildSteppedHair,
    // (Its under side, in to the head, costs a few more.)
    triangles: 256,
    hairline: 0.82,
    fringeShadow: 0.74,
    sideHair: 0.1,
    sidePaint: false,
    colorways: [
      Colorway('Cartridge grey', {
        ColorChannel.hair: 0xFF8A8CA0,
        ColorChannel.hairLight: 0xFFE8FF5C,
      }),
      Colorway('Brick orange', {ColorChannel.hair: 0xFFE0602C}),
      Colorway('Cyan block', {
        ColorChannel.hair: 0xFF1CB4E8,
        ColorChannel.hairLight: 0xFFFFFFFF,
      }),
    ],
  ),
  const HairPart(
    id: 'twinDrills',
    label: 'Twin drills',
    build: buildTwinDrillsHair,
    hairline: 0.8,
    fringeShadow: 0.64,
    sideHair: 0.46,
    colorways: [
      Colorway('Champagne', {
        ColorChannel.hair: 0xFFF2DC9C,
        ColorChannel.hairLight: 0xFFFFFFFF,
      }),
      Colorway('Royal magenta', {
        ColorChannel.hair: 0xFFC81C8C,
        ColorChannel.hairLight: 0xFFFFB0E8,
      }),
      Colorway('Mint ice', {
        ColorChannel.hair: 0xFF8CE8C8,
        ColorChannel.hairLight: 0xFFFFFFFF,
      }),
    ],
  ),
  const HairPart(
    id: 'spaceBuns',
    label: 'Space buns',
    build: buildSpaceBunsHair,
    // (The under side closing its edge to the head costs a few more.)
    triangles: 256,
    hairline: 0.82,
    fringeShadow: 0.66,
    sideHair: 0.46,
    colorways: [
      Colorway('Cyber blue', {
        ColorChannel.hair: 0xFF3CC8F0,
        ColorChannel.hairLight: 0xFFE8FFFF,
      }),
      Colorway('Black', {ColorChannel.hair: 0xFF2A2226}),
      Colorway('Tangerine', {ColorChannel.hair: 0xFFFF8A2C}),
    ],
  ),
  const HairPart(
    id: 'pigtails',
    label: 'Pigtails',
    build: buildPigtailsHair,
    hairline: 0.84,
    fringeShadow: 0.76,
    sideHair: 0.46,
    colorways: [
      Colorway('Honey', {ColorChannel.hair: 0xFFD9A441}),
      Colorway('Grape', {
        ColorChannel.hair: 0xFF7A3CD8,
        ColorChannel.hairLight: 0xFFFF9CF0,
      }),
      Colorway('Espresso', {ColorChannel.hair: 0xFF40281C}),
    ],
  ),
  const HairPart(
    id: 'ringlets',
    label: 'Ringlets',
    build: buildRingletsHair,
    hairline: 0.82,
    fringeShadow: 0.66,
    sideHair: 0.1,
    sidePaint: false,
    colorways: [
      Colorway('Strawberry', {
        ColorChannel.hair: 0xFFF07A5C,
        ColorChannel.hairLight: 0xFFFFE0B0,
      }),
      Colorway('Electric plum', {
        ColorChannel.hair: 0xFF8C2CB4,
        ColorChannel.hairLight: 0xFF5CE8FF,
      }),
      Colorway('Jet black', {ColorChannel.hair: 0xFF2A2226}),
    ],
  ),
  const HairPart(
    id: 'wildMane',
    label: 'Wild long mane',
    build: buildWildManeHair,
    hairline: 0.82,
    fringeShadow: 0.56,
    sideHair: 0.1,
    sidePaint: false,
    colorways: [
      Colorway('Storm blue', {
        ColorChannel.hair: 0xFF2C5CB4,
        ColorChannel.hairLight: 0xFF9CE8FF,
      }),
      Colorway('White lightning', {
        ColorChannel.hair: 0xFFE8E4F4,
        ColorChannel.hairLight: 0xFFFF7CE0,
      }),
      Colorway('Raven', {
        ColorChannel.hair: 0xFF1E1A24,
        ColorChannel.hairLight: 0xFF8C7CF0,
      }),
    ],
  ),
  const HairPart(
    id: 'puffCrop80s',
    label: 'Puffy 80s crop',
    build: buildPuffCropHair,
    hairline: 0.84,
    fringeShadow: 0.7,
    sideHair: 0.5,
    colorways: [
      Colorway('Frosted tips', {
        ColorChannel.hair: 0xFF7A4A2C,
        ColorChannel.hairLight: 0xFFFFE89C,
      }),
      Colorway('Hot magenta', {
        ColorChannel.hair: 0xFFE02C8C,
        ColorChannel.hairLight: 0xFFFFC04A,
      }),
      Colorway('Teal rinse', {
        ColorChannel.hair: 0xFF1C8C8C,
        ColorChannel.hairLight: 0xFFB8FFE0,
      }),
    ],
  ),
  const HairPart(
    id: 'longStraight',
    label: 'Long and straight, combed back',
    build: buildLongStraightHair,
    hairline: 0.88,
    sideHair: 0.3,
    colorways: [
      Colorway('Chestnut', {ColorChannel.hair: 0xFF6A3A22}),
      Colorway('Mint', {
        ColorChannel.hair: 0xFF7CE0B8,
        ColorChannel.hairLight: 0xFFF0FFF0,
      }),
      Colorway('Ink blue', {
        ColorChannel.hair: 0xFF22306A,
        ColorChannel.hairLight: 0xFF5C9CFF,
      }),
      Colorway('Peach', {
        ColorChannel.hair: 0xFFFFA07A,
        ColorChannel.hairLight: 0xFFFFF0C8,
      }),
    ],
  ),
  const HairPart(
    id: 'bigPerm',
    label: 'Big curly perm',
    build: buildPermHair,
    paintHair: paintCoilHair,
    hairline: 0.82,
    fringeShadow: 0.68,
    sideHair: 0.1,
    sidePaint: false,
    colorways: [
      Colorway('Copper', {
        ColorChannel.hair: 0xFFC8562C,
        ColorChannel.hairLight: 0xFFFFC07A,
      }),
      Colorway('Ultraviolet', {
        ColorChannel.hair: 0xFF5A2CC8,
        ColorChannel.hairLight: 0xFFFF7AE0,
      }),
      Colorway('Seafoam', {
        ColorChannel.hair: 0xFF2CA890,
        ColorChannel.hairLight: 0xFFF0FF9C,
      }),
    ],
  ),
  const HairPart(
    id: 'pageboyBob',
    label: 'Pageboy bob, heavy fringe',
    build: buildPageboyHair,
    hairline: 0.82,
    fringeShadow: 0.56,
    sideHair: 0.1,
    sidePaint: false,
    colorways: [
      Colorway('Cherry cola', {
        ColorChannel.hair: 0xFF7A1C2C,
        ColorChannel.hairLight: 0xFFFF6A5C,
      }),
      Colorway('Blue-black', {
        ColorChannel.hair: 0xFF1C2244,
        ColorChannel.hairLight: 0xFF4AA8FF,
      }),
      Colorway('Acid lime', {
        ColorChannel.hair: 0xFFA8E02C,
        ColorChannel.hairLight: 0xFFFFFFB0,
      }),
    ],
  ),
  const HairPart(
    id: 'sideTail',
    label: 'Side ponytail',
    build: buildSideTailHair,
    hairline: 0.82,
    fringeShadow: 0.68,
    sideHair: 0.46,
    colorways: [
      Colorway('Bubblegum', {
        ColorChannel.hair: 0xFFFF8CC0,
        ColorChannel.hairLight: 0xFFFFE8F4,
      }),
      Colorway('Sandy', {ColorChannel.hair: 0xFFD8A85C}),
      Colorway('Midnight', {
        ColorChannel.hair: 0xFF2A2440,
        ColorChannel.hairLight: 0xFF8C7AE0,
      }),
    ],
  ),
  const HairPart(
    id: 'undercutSweep',
    label: 'Undercut, swept to one side',
    build: buildUndercutSweepHair,
    hairline: 0.84,
    fringeShadow: 0.7,
    sideHair: 0.5,
    sideCut: 'fade',
    colorways: [
      Colorway('Oxblood', {
        ColorChannel.hair: 0xFFB0283C,
        ColorChannel.hairLight: 0xFFFF8C7C,
      }),
      Colorway('Acid teal', {
        ColorChannel.hair: 0xFF18B8A8,
        ColorChannel.hairLight: 0xFFE0FF6C,
      }),
      Colorway('Ink, violet shine', {
        ColorChannel.hair: 0xFF1C1830,
        ColorChannel.hairLight: 0xFFB06CFF,
      }),
      Colorway('Peroxide', {
        ColorChannel.hair: 0xFFF4EAB8,
        ColorChannel.hairLight: 0xFFFFFFFF,
      }),
    ],
  ),
  const HairPart(
    id: 'drillTails',
    label: 'Giant drill twin-tails',
    build: buildDrillTailsHair,
    // (The under side closing its edge to the head costs a few more.)
    triangles: 256,
    hairline: 0.8,
    fringeShadow: 0.66,
    sideHair: 0.46,
    colorways: [
      Colorway('Ash blonde', {
        ColorChannel.hair: 0xFFD8CC9C,
        ColorChannel.hairLight: 0xFFFFFFE0,
      }),
      Colorway('Candy pink', {
        ColorChannel.hair: 0xFFFF7CB4,
        ColorChannel.hairLight: 0xFFFFE0F0,
      }),
      Colorway('Midnight blue', {
        ColorChannel.hair: 0xFF24348C,
        ColorChannel.hairLight: 0xFF8CB8FF,
      }),
      Colorway('Lilac', {
        ColorChannel.hair: 0xFFB89CF0,
        ColorChannel.hairLight: 0xFFFFFFFF,
      }),
    ],
  ),
  const HairPart(
    id: 'spikyPigtails',
    label: 'Giant spiky pigtails',
    build: buildSpikyPigtailsHair,
    hairline: 0.82,
    fringeShadow: 0.64,
    sideHair: 0.46,
    colorways: [
      Colorway('Traffic orange', {
        ColorChannel.hair: 0xFFFF7A1C,
        ColorChannel.hairLight: 0xFFFFE06C,
      }),
      Colorway('Electric blue', {
        ColorChannel.hair: 0xFF2C7CFF,
        ColorChannel.hairLight: 0xFFB0F0FF,
      }),
      Colorway('Slime green', {
        ColorChannel.hair: 0xFF8CE02C,
        ColorChannel.hairLight: 0xFFF4FFB0,
      }),
    ],
  ),
  const HairPart(
    id: 'catMane',
    label: 'Cat-ear mane',
    build: buildCatManeHair,
    hairline: 0.82,
    fringeShadow: 0.6,
    sideHair: 0.5,
    sidePaint: false,
    colorways: [
      Colorway('Snow, ice shine', {
        ColorChannel.hair: 0xFFE8ECF4,
        ColorChannel.hairLight: 0xFFFFFFFF,
      }),
      Colorway('Tiger', {
        ColorChannel.hair: 0xFFF08C1C,
        ColorChannel.hairLight: 0xFFFFE8A0,
      }),
      Colorway('Panther, magenta shine', {
        ColorChannel.hair: 0xFF201C2C,
        ColorChannel.hairLight: 0xFFFF4CC8,
      }),
      Colorway('Seafoam', {
        ColorChannel.hair: 0xFF5CD8B8,
        ColorChannel.hairLight: 0xFFE8FFF0,
      }),
    ],
  ),
  const HairPart(
    id: 'braidAntenna',
    label: 'Side braid, antenna strand',
    build: buildBraidAntennaHair,
    hairline: 0.82,
    fringeShadow: 0.62,
    sideHair: 0.46,
    colorways: [
      Colorway('Wheat gold', {
        ColorChannel.hair: 0xFFE8C04C,
        ColorChannel.hairLight: 0xFFFFF4B0,
      }),
      Colorway('Cobalt', {
        ColorChannel.hair: 0xFF2C4CC8,
        ColorChannel.hairLight: 0xFF9CD0FF,
      }),
      Colorway('Rosewood', {
        ColorChannel.hair: 0xFF8C2C4C,
        ColorChannel.hairLight: 0xFFFF9CB0,
      }),
      Colorway('Silver', {
        ColorChannel.hair: 0xFFC4C8D8,
        ColorChannel.hairLight: 0xFFFFFFFF,
      }),
    ],
  ),
  const HairPart(
    id: 'sideBraid',
    label: 'Side braid over the shoulder',
    build: buildSideBraidHair,
    hairline: 0.82,
    fringeShadow: 0.62,
    sideHair: 0.46,
    colorways: [
      Colorway('Espresso', {
        ColorChannel.hair: 0xFF2A1E1C,
        ColorChannel.hairLight: 0xFF5A4038,
      }),
      Colorway('Copper', {
        ColorChannel.hair: 0xFFB0562A,
        ColorChannel.hairLight: 0xFFF0A070,
      }),
      Colorway('Lilac', {
        ColorChannel.hair: 0xFFA88AD8,
        ColorChannel.hairLight: 0xFFE8DAFF,
      }),
      Colorway('Honey', {
        ColorChannel.hair: 0xFFD8A048,
        ColorChannel.hairLight: 0xFFFFE0A0,
      }),
    ],
  ),
  const HairPart(
    id: 'highSideTail',
    label: 'High side ponytail',
    build: buildHighSideTailHair,
    hairline: 0.8,
    fringeShadow: 0.66,
    sideHair: 0.46,
    colorways: [
      Colorway('Tangerine', {
        ColorChannel.hair: 0xFFFF8C28,
        ColorChannel.hairLight: 0xFFFFE08C,
      }),
      Colorway('Mint', {
        ColorChannel.hair: 0xFF5CE0B0,
        ColorChannel.hairLight: 0xFFE8FFF0,
      }),
      Colorway('Plum', {
        ColorChannel.hair: 0xFF6C2C8C,
        ColorChannel.hairLight: 0xFFE08CFF,
      }),
      Colorway('Chestnut', {
        ColorChannel.hair: 0xFF7C4828,
        ColorChannel.hairLight: 0xFFD89C5C,
      }),
    ],
  ),
  const HairPart(
    id: 'flippedBob',
    label: 'Flipped bob',
    build: buildFlippedBobHair,
    hairline: 0.8,
    fringeShadow: 0.66,
    sideHair: 0.3,
    colorways: [
      Colorway('Hot coral', {
        ColorChannel.hair: 0xFFFF5C5C,
        ColorChannel.hairLight: 0xFFFFD0A0,
      }),
      Colorway('Lagoon', {
        ColorChannel.hair: 0xFF1890C8,
        ColorChannel.hairLight: 0xFF8CFFE8,
      }),
      Colorway('Lime soda', {
        ColorChannel.hair: 0xFFA8E02C,
        ColorChannel.hairLight: 0xFFFFFFA0,
      }),
      Colorway('Liquorice, pink shine', {
        ColorChannel.hair: 0xFF1C1420,
        ColorChannel.hairLight: 0xFFFF6CB4,
      }),
    ],
  ),
  const HairPart(
    id: 'sweptUpSpikes',
    label: 'Swept-up spikes',
    build: buildSweptUpSpikesHair,
    hairline: 0.9,
    fringeShadow: 0.0,
    sideHair: 0.5,
    colorways: [
      Colorway('Sun yellow', {
        ColorChannel.hair: 0xFFFFD428,
        ColorChannel.hairLight: 0xFFFFFFC0,
      }),
      Colorway('Violet', {
        ColorChannel.hair: 0xFF7C3CE0,
        ColorChannel.hairLight: 0xFFE0B4FF,
      }),
      Colorway('Fire red', {
        ColorChannel.hair: 0xFFE83418,
        ColorChannel.hairLight: 0xFFFFB05C,
      }),
      Colorway('Ice white', {
        ColorChannel.hair: 0xFFE4F0F8,
        ColorChannel.hairLight: 0xFFFFFFFF,
      }),
    ],
  ),
  const HairPart(
    id: 'pointBob',
    label: 'Angular bob, long points',
    build: buildPointBobHair,
    hairline: 0.78,
    fringeShadow: 0.62,
    sideHair: 0.3,
    colorways: [
      Colorway('Ultramarine', {
        ColorChannel.hair: 0xFF2838C8,
        ColorChannel.hairLight: 0xFF8CC8FF,
      }),
      Colorway('Magenta', {
        ColorChannel.hair: 0xFFE028A0,
        ColorChannel.hairLight: 0xFFFFB4E0,
      }),
      Colorway('Copper, gold shine', {
        ColorChannel.hair: 0xFFC85C1C,
        ColorChannel.hairLight: 0xFFFFD86C,
      }),
      Colorway('Jade', {
        ColorChannel.hair: 0xFF18A06C,
        ColorChannel.hairLight: 0xFFB4FFD0,
      }),
    ],
  ),
  const HairPart(
    id: 'longWaves',
    label: 'Long waves, centre parting',
    build: buildLongWavesHair,
    hairline: 0.86,
    fringeShadow: 0.6,
    sideHair: 0.4,
    colorways: [
      Colorway('Rose gold', {
        ColorChannel.hair: 0xFFF09C8C,
        ColorChannel.hairLight: 0xFFFFE8D0,
      }),
      Colorway('Seaweed', {
        ColorChannel.hair: 0xFF1C8C6C,
        ColorChannel.hairLight: 0xFF9CF0B4,
      }),
      Colorway('Butter', {
        ColorChannel.hair: 0xFFF8E08C,
        ColorChannel.hairLight: 0xFFFFFFE8,
      }),
      Colorway('Indigo', {
        ColorChannel.hair: 0xFF34288C,
        ColorChannel.hairLight: 0xFF9C8CFF,
      }),
    ],
  ),
  const HairPart(
    id: 'choppyBob',
    label: 'Choppy bob, long uneven bangs',
    build: buildChoppyBobHair,
    hairline: 0.8,
    fringeShadow: 0.6,
    sideHair: 0.3,
    colorways: [
      Colorway('Petrol blue', {
        ColorChannel.hair: 0xFF14506C,
        ColorChannel.hairLight: 0xFF5CE0E8,
      }),
      Colorway('Tomato', {
        ColorChannel.hair: 0xFFE83C28,
        ColorChannel.hairLight: 0xFFFFC06C,
      }),
      Colorway('Orchid', {
        ColorChannel.hair: 0xFFC85CE0,
        ColorChannel.hairLight: 0xFFFFD0F8,
      }),
      Colorway('Moss, yellow shine', {
        ColorChannel.hair: 0xFF4C6C1C,
        ColorChannel.hairLight: 0xFFE8F03C,
      }),
    ],
  ),

  const HairPart(
    id: 'choppyPixie',
    label: 'Short choppy pixie',
    build: buildChoppyPixieHair,
    hairline: 0.86,
    fringeShadow: 0.74,
    sideHair: 0.6,
    colorways: [
      Colorway('Mango', {
        ColorChannel.hair: 0xFFFFA41C,
        ColorChannel.hairLight: 0xFFFFF08C,
      }),
      Colorway('Aqua', {
        ColorChannel.hair: 0xFF28C8D8,
        ColorChannel.hairLight: 0xFFD0FFFF,
      }),
      Colorway('Raspberry', {
        ColorChannel.hair: 0xFFD82870,
        ColorChannel.hairLight: 0xFFFFA0C8,
      }),
      Colorway('Graphite, mint shine', {
        ColorChannel.hair: 0xFF2C3038,
        ColorChannel.hairLight: 0xFF6CF0C0,
      }),
    ],
  ),
  const HairPart(
    id: 'heavyBangsLong',
    label: 'Long and straight, heavy bangs',
    build: buildHeavyBangsLongHair,
    hairline: 0.78,
    fringeShadow: 0.5,
    sideHair: 0.3,
    colorways: [
      Colorway('Raven, blue shine', {
        ColorChannel.hair: 0xFF14141C,
        ColorChannel.hairLight: 0xFF4C7CFF,
      }),
      Colorway('Flamingo', {
        ColorChannel.hair: 0xFFFF6C9C,
        ColorChannel.hairLight: 0xFFFFE0E8,
      }),
      Colorway('Emerald', {
        ColorChannel.hair: 0xFF0C8C4C,
        ColorChannel.hairLight: 0xFF8CFFB0,
      }),
      Colorway('Amber', {
        ColorChannel.hair: 0xFFE0841C,
        ColorChannel.hairLight: 0xFFFFE89C,
      }),
    ],
  ),
  const HairPart(
    id: 'spikyLong',
    label: 'Long spiky mane',
    build: buildSpikyLongHair,
    hairline: 0.8,
    fringeShadow: 0.6,
    sideHair: 0.4,
    colorways: [
      Colorway('Silver', {
        ColorChannel.hair: 0xFFC4CCDC,
        ColorChannel.hairLight: 0xFFFFFFFF,
      }),
      Colorway('Crimson, gold shine', {
        ColorChannel.hair: 0xFFB8182C,
        ColorChannel.hairLight: 0xFFFFD05C,
      }),
      Colorway('Ultraviolet', {
        ColorChannel.hair: 0xFF5C28D0,
        ColorChannel.hairLight: 0xFFD09CFF,
      }),
      Colorway('Sea green', {
        ColorChannel.hair: 0xFF1CA884,
        ColorChannel.hairLight: 0xFFC0FFE0,
      }),
    ],
  ),
  const HairPart(
    id: 'shaggyLayers',
    label: 'Shaggy layers, heavy bangs',
    build: buildShaggyLayersHair,
    hairline: 0.78,
    fringeShadow: 0.5,
    sideHair: 0.3,
    colorways: [
      Colorway('Burnt orange', {
        ColorChannel.hair: 0xFFD8501C,
        ColorChannel.hairLight: 0xFFFFC870,
      }),
      Colorway('Blueberry', {
        ColorChannel.hair: 0xFF3C3CB8,
        ColorChannel.hairLight: 0xFFA0B4FF,
      }),
      Colorway('Pistachio', {
        ColorChannel.hair: 0xFF8CC85C,
        ColorChannel.hairLight: 0xFFF0FFC0,
      }),
      Colorway('Wine, pink shine', {
        ColorChannel.hair: 0xFF6C1438,
        ColorChannel.hairLight: 0xFFFF7CA8,
      }),
    ],
  ),
  const HairPart(
    id: 'wavyBobLocks',
    label: 'Messy wavy bob, long side locks',
    build: buildWavyBobLocksHair,
    hairline: 0.8,
    fringeShadow: 0.62,
    sideHair: 0.3,
    colorways: [
      Colorway('Peach', {
        ColorChannel.hair: 0xFFFF9C7C,
        ColorChannel.hairLight: 0xFFFFE8D0,
      }),
      Colorway('Turquoise', {
        ColorChannel.hair: 0xFF18B0C0,
        ColorChannel.hairLight: 0xFFC0FFF8,
      }),
      Colorway('Grape', {
        ColorChannel.hair: 0xFF7C2CA8,
        ColorChannel.hairLight: 0xFFE0A0FF,
      }),
      Colorway('Sand, lime shine', {
        ColorChannel.hair: 0xFFD0B070,
        ColorChannel.hairLight: 0xFFE8FF8C,
      }),
    ],
  ),
  const HairPart(
    id: 'softSidePart',
    label: 'Soft side part',
    build: buildSoftSidePartHair,
    hairline: 0.84,
    fringeShadow: 0.68,
    sideHair: 0.6,
    colorways: [
      Colorway('Denim blue', {
        ColorChannel.hair: 0xFF3C6CB0,
        ColorChannel.hairLight: 0xFFA8D8FF,
      }),
      Colorway('Paprika', {
        ColorChannel.hair: 0xFFD0381C,
        ColorChannel.hairLight: 0xFFFFA860,
      }),
      Colorway('Fern', {
        ColorChannel.hair: 0xFF3C9C4C,
        ColorChannel.hairLight: 0xFFC8F890,
      }),
      Colorway('Charcoal, lilac shine', {
        ColorChannel.hair: 0xFF2C2834,
        ColorChannel.hairLight: 0xFFB89CFF,
      }),
    ],
  ),
  const HairPart(
    id: 'wildTufts',
    label: 'Bald, wild tufts',
    build: buildWildTuftsHair,
    hairline: 1.1,
    fringeShadow: 1.1,
    sideHair: 1.1,
    sideCut: 'bare',
    colorways: [
      Colorway('Old white', {
        ColorChannel.hair: 0xFFE4E0D8,
        ColorChannel.hairLight: 0xFFFFFFFF,
      }),
      Colorway('Thundercloud violet', {
        ColorChannel.hair: 0xFF6A4CB4,
        ColorChannel.hairLight: 0xFFFFB4F0,
      }),
      Colorway('Ember', {
        ColorChannel.hair: 0xFFD8582C,
        ColorChannel.hairLight: 0xFFFFE07C,
      }),
      Colorway('Ghost teal', {
        ColorChannel.hair: 0xFF7CCCC4,
        ColorChannel.hairLight: 0xFFF0FFF8,
      }),
    ],
  ),
  // Older heads.
  const HairPart(
    id: 'thinningTop',
    label: 'Thinning on top',
    build: buildThinningHair,
    paintHair: paintThinningHair,
    hairline: 1.1,
    fringeShadow: 1.1,
    sideHair: 0.56,
    colorways: [
      Colorway('Steel grey', {ColorChannel.hair: 0xFF8E9098}),
      Colorway('Snow white', {
        ColorChannel.hair: 0xFFEEECE6,
        ColorChannel.hairLight: 0xFFFFFFFF,
      }),
      Colorway('Boot polish', {ColorChannel.hair: 0xFF2A2226}),
    ],
  ),
  const HairPart(
    id: 'lowBun',
    label: 'Bun at the back',
    build: buildLowBunHair,
    hairline: 0.86,
    fringeShadow: 0.84,
    sideHair: 0.46,
    colorways: [
      Colorway('Snow white', {
        ColorChannel.hair: 0xFFEEECE6,
        ColorChannel.hairLight: 0xFFFFFFFF,
      }),
      Colorway('Salt and pepper', {
        ColorChannel.hair: 0xFF5C5C66,
        ColorChannel.hairLight: 0xFFE6E6EA,
      }),
      Colorway('Cherry cola', {ColorChannel.hair: 0xFF8C1430}),
    ],
  ),
  const HairPart(
    id: 'setCurls',
    label: 'Short set curls',
    build: buildSetCurlsHair,
    paintHair: paintCoilHair,
    hairline: 0.85,
    fringeShadow: 0.8,
    sideHair: 0.4,
    sidePaint: false,
    colorways: [
      Colorway('Blue rinse', {
        ColorChannel.hair: 0xFFB4C0EC,
        ColorChannel.hairLight: 0xFFF0F4FF,
      }),
      Colorway('Steel grey', {ColorChannel.hair: 0xFF8E9098}),
      Colorway('Bubblegum', {ColorChannel.hair: 0xFFFF6EB4}),
    ],
  ),
  // Worn in the hair.
  const AccessoryPart(
    id: 'jewels_cuffs',
    slot: PartSlot.locks,
    label: 'Cuffs on locs and braids',
    paint: paintHairCuffs,
    channels: [ColorChannel.jewel],
    colorways: hairJewelMetals,
  ),
  const AccessoryPart(
    id: 'jewels_rings',
    slot: PartSlot.locks,
    label: 'Rings on locs and braids',
    paint: paintHairRings,
    channels: [ColorChannel.jewel],
    colorways: hairJewelMetals,
  ),
  const AccessoryPart(
    id: 'jewels_beads',
    slot: PartSlot.locks,
    label: 'Beads on the ends',
    paint: paintHairBeads,
    channels: [ColorChannel.jewel, ColorChannel.jewel2, ColorChannel.jewel3],
    colorways: hairBeadColors,
  ),
  const AccessoryPart(
    id: 'jewels_shells',
    slot: PartSlot.locks,
    label: 'Cowrie shells and gold',
    paint: paintHairShells,
    channels: [ColorChannel.jewel, ColorChannel.jewel3],
    colorways: hairJewelMetals,
  ),
  // Tops.
  TopPart(
    id: 'cropJacket',
    label: 'Cropped track jacket',
    style: TopStyle.cropJacket,
    shapes: {'slim': _top(juno)},
    fits: const {'slim'},
    channels: const [ColorChannel.top, ColorChannel.accent, ColorChannel.under],
  ),
  TopPart(
    id: 'layeredTee',
    label: 'Tee over long sleeves',
    style: TopStyle.layeredTee,
    shapes: {'lean': _top(kei)},
    fits: const {'lean'},
    channels: const [ColorChannel.top, ColorChannel.accent, ColorChannel.under],
  ),
  TopPart(
    id: 'pufferVest',
    label: 'Puffer vest',
    style: TopStyle.pufferVest,
    shapes: {'kid': _top(bo)},
    fits: const {'kid'},
    channels: const [ColorChannel.top, ColorChannel.accent, ColorChannel.under],
  ),
  // Bottoms.
  BottomPart(
    id: 'shortsAndSlouchSocks',
    label: 'Shorts and slouch socks',
    style: LegStyle.shortsAndSlouchSocks,
    shapes: {'slim': juno.leg},
    fits: const {'slim'},
    channels: const [
      ColorChannel.bottom,
      ColorChannel.sock,
      ColorChannel.accent,
    ],
  ),
  BottomPart(
    id: 'baggyPants',
    label: 'Baggy cargo trousers',
    style: LegStyle.baggyPants,
    shapes: {'lean': kei.leg},
    fits: const {'lean'},
    channels: const [ColorChannel.bottom],
  ),
  BottomPart(
    id: 'longShorts',
    label: 'Long shorts',
    style: LegStyle.longShorts,
    shapes: {'kid': bo.leg},
    fits: const {'kid'},
    channels: const [
      ColorChannel.bottom,
      ColorChannel.accent,
      ColorChannel.sock,
    ],
  ),
  // Shoes.
  ShoePart(
    id: 'platform',
    label: 'Platform trainers',
    style: ShoeStyle.platform,
    shapes: {'slim': _shoe(juno)},
    fit: _shoeFrom(juno),
    channels: const [ColorChannel.shoe, ColorChannel.sole, ColorChannel.accent],
  ),
  ShoePart(
    id: 'skate',
    label: 'Skate shoes',
    style: ShoeStyle.skate,
    shapes: {'lean': _shoe(kei)},
    fit: _shoeFrom(kei),
    channels: const [ColorChannel.shoe, ColorChannel.sole],
  ),
  ShoePart(
    id: 'highTop',
    label: 'High-tops',
    style: ShoeStyle.highTop,
    shapes: {'kid': _shoe(bo)},
    fit: _shoeFrom(bo),
    channels: const [ColorChannel.shoe, ColorChannel.sole, ColorChannel.top],
  ),
  const SockPart(id: 'plain', label: 'As the bottom wears them'),
  ...wardrobeParts,
  // (The non-anime figures' own.)
  ...lowParts,
  ...bareParts,
  ...glassesParts,
  ...earringParts,
  ...wristParts,
  ...hairClipParts,
  ...ringParts,
  ...gloveParts,
  ...bagParts,
  ...capeParts,
  ...waistParts,
  ...faceMaskParts,
  ...necklaceParts,
];

/// The base set's bodies without their clothes (measured where their
/// skin shows, judged where it does not).
const slimForm = BodyForm(
  base: juno,
  hips: (w: 0.112, front: 0.082, back: 0.09),
  waist: (w: 0.081, front: 0.062, back: 0.062),
  chest: (w: 0.108, front: 0.088, back: 0.08),
  shoulders: (w: 0.112, front: 0.07, back: 0.07),
  upperArmR: 0.04,
  elbowR: 0.034,
  foreArmR: 0.035,
  wristR: 0.028,
  thighR: 0.075,
  kneeR: 0.046,
  calfR: 0.051,
  ankleR: 0.036,
);
const leanForm = BodyForm(
  base: kei,
  hips: (w: 0.128, front: 0.095, back: 0.1),
  waist: (w: 0.122, front: 0.092, back: 0.092),
  chest: (w: 0.158, front: 0.108, back: 0.104),
  shoulders: (w: 0.165, front: 0.09, back: 0.095),
  upperArmR: 0.048,
  elbowR: 0.042,
  foreArmR: 0.043,
  wristR: 0.036,
  thighR: 0.082,
  kneeR: 0.06,
  calfR: 0.062,
  ankleR: 0.044,
);
const kidForm = BodyForm(
  base: bo,
  hips: (w: 0.145, front: 0.118, back: 0.118),
  waist: (w: 0.15, front: 0.125, back: 0.12),
  chest: (w: 0.158, front: 0.13, back: 0.122),
  shoulders: (w: 0.15, front: 0.11, back: 0.11),
  upperArmR: 0.05,
  elbowR: 0.046,
  foreArmR: 0.046,
  wristR: 0.04,
  thighR: 0.085,
  kneeR: 0.062,
  calfR: 0.056,
  ankleR: 0.04,
);
