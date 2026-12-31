// The low-poly figures' short skirts, the second piece of the dresses of
// `low_photo_dress_tops.dart` (the same colourways by the same names), and
// what goes with its swimwear, from the owner's photos.
import '../parts.dart';
import 'low_parts.dart';
import 'low_skirt.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

final lowPhotoSkirts = <LowPart>[
  LowPart(
    id: 'low_skirt_shirt_rainbow',
    slot: PartSlot.bottom,
    label: 'Shirt-dress skirt, rainbow stripes',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.06, length: 0.32, flare: 0.24, soft: 0.01),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.rainbow,
        at: 0.021,
      ),
      sewn: {LowSkirtSewn.sash},
      folds: 0.6,
    ),
    own: const {
      ColorChannel.bottom: 0xFFF05A4A,
      ColorChannel.bottomTrim: 0xFFFFC83A,
      ColorChannel.bottomMetal: 0xFF2AA88A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Second stripe and sash',
      ColorChannel.bottomMetal: 'Third stripe',
    },
    colorways: const [
      Colorway('Sherbet', {
        ColorChannel.bottom: 0xFFFFB0C8,
        ColorChannel.bottomTrim: 0xFFFFE9A0,
        ColorChannel.bottomMetal: 0xFFA8E8D0,
      }),
      Colorway('Dusk', {
        ColorChannel.bottom: 0xFF2A2E62,
        ColorChannel.bottomTrim: 0xFF8A3A9A,
        ColorChannel.bottomMetal: 0xFFF0605A,
      }),
      Colorway('Lagoon', {
        ColorChannel.bottom: 0xFF0F6E78,
        ColorChannel.bottomTrim: 0xFF5AD0C8,
        ColorChannel.bottomMetal: 0xFFFFF4D8,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_shirt_cord',
    slot: PartSlot.bottom,
    label: 'Corduroy shirt-dress skirt',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.06, length: 0.31, flare: 0.2, soft: 0.006),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.cord),
      sewn: {LowSkirtSewn.buttons, LowSkirtSewn.sash},
      folds: 0.5,
    ),
    own: const {
      ColorChannel.bottom: 0xFF7A7A3A,
      ColorChannel.bottomTrim: 0xFF5E5E2A,
      ColorChannel.bottomMetal: 0xFFE8D8A8,
    },
    names: const {
      ColorChannel.bottomTrim: 'Sash',
      ColorChannel.bottomMetal: 'Buttons',
    },
    colorways: const [
      Colorway('Rust', {
        ColorChannel.bottom: 0xFFB8502A,
        ColorChannel.bottomTrim: 0xFF8A3418,
        ColorChannel.bottomMetal: 0xFFFFE9C0,
      }),
      Colorway('Plum', {
        ColorChannel.bottom: 0xFF6A2A5A,
        ColorChannel.bottomTrim: 0xFFF0B84A,
        ColorChannel.bottomMetal: 0xFFF0B84A,
      }),
      Colorway('Teal', {
        ColorChannel.bottom: 0xFF1A6A74,
        ColorChannel.bottomTrim: 0xFFFF9A7A,
        ColorChannel.bottomMetal: 0xFFFF9A7A,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_sun',
    slot: PartSlot.bottom,
    label: 'Sundress skirt, two tiers',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.06,
        length: 0.33,
        flare: 0.26,
        tiers: [0.55],
        ruffle: 0.02,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.twill, fade: 0),
      sewn: {LowSkirtSewn.gathers},
      folds: 0.7,
      grey: 0.5,
    ),
    own: const {ColorChannel.bottom: 0xFF232227},
    names: const {},
    colorways: const [
      Colorway('Tomato', {ColorChannel.bottom: 0xFFE0402E}),
      Colorway('Sunflower', {ColorChannel.bottom: 0xFFFFC82E}),
      Colorway('Periwinkle', {ColorChannel.bottom: 0xFF7A8AF0}),
    ],
  ),
  LowPart(
    id: 'low_skirt_shimmer',
    slot: PartSlot.bottom,
    label: 'Slip-dress skirt, shimmering',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.055,
        length: 0.28,
        flare: 0.05,
        ease: 0.008,
        fan: 0.12,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.satin),
      sewn: {LowSkirtSewn.ruched},
      folds: 0.4,
    ),
    own: const {ColorChannel.bottom: 0xFF3A7AD8},
    names: const {},
    colorways: const [
      Colorway('Copper', {ColorChannel.bottom: 0xFFD0703A}),
      Colorway('Emerald', {ColorChannel.bottom: 0xFF0F9A62}),
      Colorway('Orchid', {ColorChannel.bottom: 0xFFC85AC8}),
    ],
  ),
  LowPart(
    id: 'low_skirt_flowers_big',
    slot: PartSlot.bottom,
    label: 'Mini skirt, big cloth flowers',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.055, length: 0.29, flare: 0.16),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.twill, fade: 0),
      sewn: {LowSkirtSewn.bigFlowers},
      folds: 0.4,
    ),
    own: const {
      ColorChannel.bottom: 0xFF222126,
      ColorChannel.bottomTrim: 0xFFF8F6F0,
      ColorChannel.bottomMetal: 0xFFF0E4C8,
    },
    names: const {
      ColorChannel.bottomTrim: 'Flowers',
      ColorChannel.bottomMetal: 'Pearls in them',
    },
    colorways: const [
      Colorway('Pink and red', {
        ColorChannel.bottom: 0xFFF9A8C4,
        ColorChannel.bottomTrim: 0xFFD8203A,
        ColorChannel.bottomMetal: 0xFFFFE27A,
      }),
      Colorway('Navy and sun', {
        ColorChannel.bottom: 0xFF22305A,
        ColorChannel.bottomTrim: 0xFFFFD93A,
        ColorChannel.bottomMetal: 0xFFFF8A2A,
      }),
      Colorway('Mint and coral', {
        ColorChannel.bottom: 0xFFA8E8D0,
        ColorChannel.bottomTrim: 0xFFFF7A6A,
        ColorChannel.bottomMetal: 0xFFFFF4DC,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_clasp',
    slot: PartSlot.bottom,
    label: 'Gathered mini, a clasp at the hip',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.055,
        length: 0.29,
        flare: 0.04,
        ease: 0.009,
        fan: 0.1,
      ),
    ),
    paint: const LowSkirtPaint(
      sewn: {LowSkirtSewn.drape, LowSkirtSewn.tab},
      folds: 0.4,
    ),
    own: const {
      ColorChannel.bottom: 0xFF6E1630,
      ColorChannel.bottomMetal: 0xFFE0B04A,
    },
    names: const {ColorChannel.bottomMetal: 'Clasp'},
    colorways: const [
      Colorway('Bottle green', {
        ColorChannel.bottom: 0xFF1A5A40,
        ColorChannel.bottomMetal: 0xFFE8E4D8,
      }),
      Colorway('Tangerine', {
        ColorChannel.bottom: 0xFFF0702A,
        ColorChannel.bottomMetal: 0xFFFFF0C8,
      }),
      Colorway('Cobalt', {
        ColorChannel.bottom: 0xFF2448C8,
        ColorChannel.bottomMetal: 0xFFF0F0F4,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_puff_flowers',
    slot: PartSlot.bottom,
    label: 'Full short skirt, flowers',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.06, length: 0.32, flare: 0.36, soft: 0.02),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.flowers,
        at: 0.066,
      ),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.gathers},
      folds: 0.6,
    ),
    own: const {
      ColorChannel.bottom: 0xFFFFD0B0,
      ColorChannel.bottomTrim: 0xFFF0705A,
      ColorChannel.bottomMetal: 0xFFFFE27A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Flowers',
      ColorChannel.bottomMetal: 'Their middles',
    },
    colorways: const [
      Colorway('Blue evening', {
        ColorChannel.bottom: 0xFF8AB8E8,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
        ColorChannel.bottomMetal: 0xFFFFD93A,
      }),
      Colorway('Black and rose', {
        ColorChannel.bottom: 0xFF26252B,
        ColorChannel.bottomTrim: 0xFFF0487A,
        ColorChannel.bottomMetal: 0xFFFFD93A,
      }),
      Colorway('Lemon and violet', {
        ColorChannel.bottom: 0xFFFFF0A0,
        ColorChannel.bottomTrim: 0xFF8A5AD8,
        ColorChannel.bottomMetal: 0xFFFF9A3A,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_wrap',
    slot: PartSlot.bottom,
    label: 'Wrapped swim skirt, tied at the side',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.05, length: 0.27, flare: 0.22, soft: 0.008),
    ),
    paint: const LowSkirtPaint(sewn: {LowSkirtSewn.wrap}, folds: 0.5),
    own: const {
      ColorChannel.bottom: 0xFF1F2026,
      ColorChannel.bottomTrim: 0xFF4A4C58,
      ColorChannel.bottomMetal: 0xFF4A4C58,
    },
    names: const {
      ColorChannel.bottomTrim: 'Edge',
      ColorChannel.bottomMetal: 'Bow',
    },
    colorways: const [
      Colorway('Green and mint', {
        ColorChannel.bottom: 0xFF0F6A4C,
        ColorChannel.bottomTrim: 0xFFA8F0D0,
        ColorChannel.bottomMetal: 0xFF2A9A74,
      }),
      Colorway('Coral and cream', {
        ColorChannel.bottom: 0xFFFF6A5A,
        ColorChannel.bottomTrim: 0xFFFFF0DC,
        ColorChannel.bottomMetal: 0xFFFFF0DC,
      }),
      Colorway('Violet and pink', {
        ColorChannel.bottom: 0xFF6A3AC0,
        ColorChannel.bottomTrim: 0xFFFF8AC8,
        ColorChannel.bottomMetal: 0xFFFF8AC8,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_school',
    slot: PartSlot.bottom,
    label: 'School skirt, pleated',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.055, length: 0.41, flare: 0.095, wave: 0.012),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.twill, fade: 0.1),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.yoke},
      pleats: 18,
      pleatsFrom: 0.22,
      folds: 0,
    ),
    own: const {ColorChannel.bottom: 0xFF6A707C},
    names: const {},
    colorways: const [
      Colorway('Navy', {ColorChannel.bottom: 0xFF22305A}),
      Colorway('Bottle green', {ColorChannel.bottom: 0xFF1E5A3C}),
      Colorway('Maroon', {ColorChannel.bottom: 0xFF6A1A2E}),
    ],
  ),
  LowPart(
    id: 'low_skirt_night',
    slot: PartSlot.bottom,
    label: 'Nightdress skirt, lace hem',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.06, length: 0.31, flare: 0.22, soft: 0.012),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.satin),
      sewn: {LowSkirtSewn.lace},
      folds: 0.7,
    ),
    own: const {
      ColorChannel.bottom: 0xFF8AB4E8,
      ColorChannel.bottomTrim: 0xFFF4F6FA,
    },
    names: const {ColorChannel.bottomTrim: 'Lace'},
    colorways: const [
      Colorway('Ivory and gold', {
        ColorChannel.bottom: 0xFFF6EEDC,
        ColorChannel.bottomTrim: 0xFFD8B87A,
      }),
      Colorway('Pink and wine', {
        ColorChannel.bottom: 0xFFF8B8CC,
        ColorChannel.bottomTrim: 0xFF7A1A3C,
      }),
      Colorway('Black and teal', {
        ColorChannel.bottom: 0xFF26262B,
        ColorChannel.bottomTrim: 0xFF2AB8A8,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_brocade',
    slot: PartSlot.bottom,
    label: 'Brocade shorts',
    cut: LowBottomCut(LowLegCuts.cutoffs, rise: 0.07),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.brocade,
        at: 0.082,
        waist: LowWaist.elastic,
        folds: 0.5,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF1E4A6A,
      ColorChannel.bottomTrim: 0xFFD8B45A,
      ColorChannel.bottomMetal: 0xFFF0E0B0,
    },
    names: const {
      ColorChannel.bottomTrim: 'Leaves',
      ColorChannel.bottomMetal: 'Buds',
    },
    colorways: const [
      Colorway('Plum and rose', {
        ColorChannel.bottom: 0xFF5A1E4A,
        ColorChannel.bottomTrim: 0xFFF09AB8,
        ColorChannel.bottomMetal: 0xFFFFE0A0,
      }),
      Colorway('Cream and jade', {
        ColorChannel.bottom: 0xFFF4ECD8,
        ColorChannel.bottomTrim: 0xFF2A9A7A,
        ColorChannel.bottomMetal: 0xFFE0703A,
      }),
      Colorway('Black and red', {
        ColorChannel.bottom: 0xFF222126,
        ColorChannel.bottomTrim: 0xFFD0283A,
        ColorChannel.bottomMetal: 0xFFF0C050,
      }),
    ],
  ),
  LowPart(
    id: 'low_swim_bottoms_sport',
    slot: PartSlot.underpants,
    label: 'Sporty swim bottoms, bright edges',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        high: 0.012,
        side: -0.045,
        waist: LowEdge.bound,
        edge: LowEdge.bound,
        curved: true,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFF232227,
      ColorChannel.underpantsTrim: 0xFFC4F03C,
    },
    names: const {ColorChannel.underpantsTrim: 'Edges'},
    colorways: const [
      Colorway('Coral and teal', {
        ColorChannel.underpants: 0xFFFF6A5A,
        ColorChannel.underpantsTrim: 0xFF128A8A,
      }),
      Colorway('Blue and orange', {
        ColorChannel.underpants: 0xFF2A5AE0,
        ColorChannel.underpantsTrim: 0xFFFF9A2A,
      }),
      Colorway('White and pink', {
        ColorChannel.underpants: 0xFFF6F6F4,
        ColorChannel.underpantsTrim: 0xFFFF4A9A,
      }),
    ],
  ),
  LowPart(
    id: 'low_swim_bottoms_high',
    slot: PartSlot.underpants,
    label: 'High-waisted swim bottoms',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(high: 0.085, side: -0.04, band: 0.02, curved: true),
    ),
    own: const {
      ColorChannel.underpants: 0xFFD02A8A,
      ColorChannel.underpantsTrim: 0xFFD02A8A,
    },
    names: const {ColorChannel.underpantsTrim: 'Waistband'},
    colorways: const [
      Colorway('Lime', {
        ColorChannel.underpants: 0xFFA8D83A,
        ColorChannel.underpantsTrim: 0xFFA8D83A,
      }),
      Colorway('Turquoise', {
        ColorChannel.underpants: 0xFF1FB0B8,
        ColorChannel.underpantsTrim: 0xFF1FB0B8,
      }),
      Colorway('Black', {
        ColorChannel.underpants: 0xFF26262B,
        ColorChannel.underpantsTrim: 0xFF26262B,
      }),
    ],
  ),
  LowPart(
    id: 'low_swim_bottoms_low',
    slot: PartSlot.underpants,
    label: 'Swim bottoms',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(high: -0.002, side: -0.05, dip: 0.008, curved: true),
    ),
    own: const {ColorChannel.underpants: 0xFFC8202E},
    names: const {},
    colorways: const [
      Colorway('Emerald', {ColorChannel.underpants: 0xFF0F7A54}),
      Colorway('Marigold', {ColorChannel.underpants: 0xFFFFB82A}),
      Colorway('Navy', {ColorChannel.underpants: 0xFF22305A}),
    ],
  ),
];
