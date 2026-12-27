// The low-poly figures' skirts, from the owner's photos (their cut:
// `low_skirt.dart`, their picture: `ps2_skirt_paint.dart`).
import '../parts.dart';
import 'low_parts.dart';
import 'low_skirt.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

final lowSkirts = <LowPart>[
  LowPart(
    id: 'low_skirt_tennis',
    slot: PartSlot.bottom,
    label: 'Pleated tennis skirt',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.055, length: 0.285, flare: 0.34, wave: 0.02),
    ),
    paint: const LowSkirtPaint(
      sewn: {LowSkirtSewn.band, LowSkirtSewn.hemStripes},
      pleats: 24,
      folds: 0,
      grey: 0.9,
    ),
    own: const {
      ColorChannel.bottom: 0xFF26262C,
      ColorChannel.bottomTrim: 0xFFF4F4F2,
    },
    names: const {ColorChannel.bottomTrim: 'Hem stripes'},
    colorways: const [
      Colorway('Lemon', {
        ColorChannel.bottom: 0xFFF2DC6A,
        ColorChannel.bottomTrim: 0xFFE8503A,
      }),
      Colorway('Pool', {
        ColorChannel.bottom: 0xFF35B5C4,
        ColorChannel.bottomTrim: 0xFFFFE9C8,
      }),
      Colorway('Plum', {
        ColorChannel.bottom: 0xFF6B2C66,
        ColorChannel.bottomTrim: 0xFFB9E34C,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_denim_snaps',
    slot: PartSlot.bottom,
    label: 'Denim skirt with snaps',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.06,
        length: 0.335,
        flare: 0.3,
        soft: 0.01,
        fan: 0.55,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(fade: 0.3, stitch: true),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.topstitch, LowSkirtSewn.snaps},
      folds: 0.45,
    ),
    own: const {
      ColorChannel.bottom: 0xFF1F3054,
      ColorChannel.bottomTrim: 0xFFE9E6DC,
      ColorChannel.bottomMetal: 0xFFD9B56A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Snaps',
    },
    colorways: const [
      Colorway('Tangerine', {
        ColorChannel.bottom: 0xFFE0702E,
        ColorChannel.bottomTrim: 0xFFFFF0D0,
        ColorChannel.bottomMetal: 0xFFDADCE2,
      }),
      Colorway('Moss', {
        ColorChannel.bottom: 0xFF55703A,
        ColorChannel.bottomTrim: 0xFFF6C95A,
        ColorChannel.bottomMetal: 0xFFE2C078,
      }),
      Colorway('Orchid', {
        ColorChannel.bottom: 0xFFA868B8,
        ColorChannel.bottomTrim: 0xFFE8F6FF,
        ColorChannel.bottomMetal: 0xFFDADCE2,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_tiers_chains',
    slot: PartSlot.bottom,
    label: 'Ruffled tiers, heart belt and chains',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.06,
        length: 0.33,
        flare: 0.26,
        tiers: [0.25, 0.5, 0.75],
        ruffle: 0.022,
      ),
    ),
    paint: const LowSkirtPaint(
      sewn: {LowSkirtSewn.belt, LowSkirtSewn.chains},
      folds: 0.6,
      grey: 0.9,
    ),
    own: const {
      ColorChannel.bottom: 0xFF29282F,
      ColorChannel.bottomMetal: 0xFFC9CCD4,
    },
    names: const {ColorChannel.bottomMetal: 'Buckle and chains'},
    colorways: const [
      Colorway('Cherry', {
        ColorChannel.bottom: 0xFFB0203C,
        ColorChannel.bottomMetal: 0xFFE3C878,
      }),
      Colorway('Ultraviolet', {
        ColorChannel.bottom: 0xFF5A38B8,
        ColorChannel.bottomMetal: 0xFF9FF0E0,
      }),
      Colorway('Mint', {
        ColorChannel.bottom: 0xFF8FD8B8,
        ColorChannel.bottomMetal: 0xFFE07AA8,
      }),
    ],
  ),
];
