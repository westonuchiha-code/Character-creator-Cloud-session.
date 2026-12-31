// The low-poly figures' skirts, from the owner's photos (their cut:
// `low_skirt.dart`, their picture: `ps2_skirt_paint.dart`).
import '../parts.dart';
import 'low_parts.dart';
import 'low_skirt.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

final lowSkirts = <LowPart>[
  LowPart(
    id: 'low_dress_denim',
    slot: PartSlot.bottom,
    label: 'Long denim dress, buttoned',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.1,
        length: 0.8,
        flare: 0.13,
        soft: 0.012,
        fan: 0.4,
      ),
      bib: true,
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(fade: 0.35, stitch: true),
      sewn: {LowSkirtSewn.topstitch, LowSkirtSewn.buttons},
      folds: 0.7,
    ),
    own: const {
      ColorChannel.bottom: 0xFF5F82B4,
      ColorChannel.bottomTrim: 0xFFE8D8A8,
      ColorChannel.bottomMetal: 0xFFD8B070,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Buttons',
    },
    colorways: const [
      Colorway('Hibiscus', {
        ColorChannel.bottom: 0xFFE0486A,
        ColorChannel.bottomTrim: 0xFFFFE9A0,
        ColorChannel.bottomMetal: 0xFFF4F0E6,
      }),
      Colorway('Lagoon', {
        ColorChannel.bottom: 0xFF1F9A96,
        ColorChannel.bottomTrim: 0xFFFF9A6A,
        ColorChannel.bottomMetal: 0xFFF6E27A,
      }),
      Colorway('Aubergine', {
        ColorChannel.bottom: 0xFF4E2A62,
        ColorChannel.bottomTrim: 0xFFB8E04A,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
      Colorway('Marigold', {
        ColorChannel.bottom: 0xFFE8A02A,
        ColorChannel.bottomTrim: 0xFF7A2A4A,
        ColorChannel.bottomMetal: 0xFF7A2A4A,
      }),
    ],
  ),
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
  LowPart(
    id: 'low_skirt_box_pleat',
    slot: PartSlot.bottom,
    label: 'Box-pleated skirt with a tab',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.05,
        length: 0.3,
        flare: 0.3,
        wave: 0.02,
        hug: 0.05,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.twill, fade: 0.3),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.tab, LowSkirtSewn.yoke},
      pleats: 12,
      pleatsFrom: 0.3,
      folds: 0,
    ),
    own: const {
      ColorChannel.bottom: 0xFFC9A878,
      ColorChannel.bottomMetal: 0xFF8A7350,
    },
    names: const {ColorChannel.bottomMetal: 'Buckle'},
    colorways: const [
      Colorway('Coral', {
        ColorChannel.bottom: 0xFFF07860,
        ColorChannel.bottomMetal: 0xFFFFE3A8,
      }),
      Colorway('Teal', {
        ColorChannel.bottom: 0xFF1F8A8A,
        ColorChannel.bottomMetal: 0xFFE8C870,
      }),
      Colorway('Lilac', {
        ColorChannel.bottom: 0xFFB49AE0,
        ColorChannel.bottomMetal: 0xFFE8E8F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_ruffle_soft',
    slot: PartSlot.bottom,
    label: 'Soft ruffled tiers',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.05,
        length: 0.31,
        flare: 0.22,
        tiers: [0.25, 0.5, 0.75],
        ruffle: 0.024,
      ),
    ),
    paint: const LowSkirtPaint(sewn: {LowSkirtSewn.gathers}, folds: 0.75),
    own: const {ColorChannel.bottom: 0xFFF2EEE6},

    colorways: const [
      Colorway('Apricot', {ColorChannel.bottom: 0xFFF7B07A}),
      Colorway('Sky', {ColorChannel.bottom: 0xFF9CCBF2}),
      Colorway('Black cherry', {ColorChannel.bottom: 0xFF5A1838}),
    ],
  ),
  LowPart(
    id: 'low_skirt_ruffle_dip',
    slot: PartSlot.bottom,
    label: 'Ruffles, long on one side',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.048,
        length: 0.308,
        flare: 0.28,
        tiers: [0.25, 0.5, 0.75],
        ruffle: 0.03,
        dip: 0.13,
      ),
    ),
    paint: const LowSkirtPaint(sewn: {LowSkirtSewn.gathers}, folds: 0.8),
    own: const {ColorChannel.bottom: 0xFFF3DDD6},

    colorways: const [
      Colorway('Lagoon', {ColorChannel.bottom: 0xFF2FA8A0}),
      Colorway('Sunset', {ColorChannel.bottom: 0xFFF0603E}),
      Colorway('Violet', {ColorChannel.bottom: 0xFF8E6AD8}),
    ],
  ),
  LowPart(
    id: 'low_skirt_mini_plain',
    slot: PartSlot.bottom,
    label: 'Plain mini skirt',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.045,
        length: 0.28,
        flare: 0.16,
        soft: 0.006,
        fan: 0.4,
      ),
    ),
    paint: const LowSkirtPaint(sewn: {}, folds: 0.3, grey: 0.9),
    own: const {ColorChannel.bottom: 0xFF2B2C33},

    colorways: const [
      Colorway('Tomato', {ColorChannel.bottom: 0xFFE23A2C}),
      Colorway('Cobalt', {ColorChannel.bottom: 0xFF2A4FC8}),
      Colorway('Pistachio', {ColorChannel.bottom: 0xFFB4D67A}),
    ],
  ),
  LowPart(
    id: 'low_skirt_satin_flare',
    slot: PartSlot.bottom,
    label: 'Shiny flared skirt',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.045,
        length: 0.225,
        flare: 0.5,
        soft: 0.022,
        hug: 0.06,
      ),
    ),
    paint: const LowSkirtPaint(
      sewn: {LowSkirtSewn.band},
      folds: 1.1,
      shine: 0.8,
    ),
    own: const {ColorChannel.bottom: 0xFF5E6069},

    colorways: const [
      Colorway('Hot pink', {ColorChannel.bottom: 0xFFE8388E}),
      Colorway('Lime', {ColorChannel.bottom: 0xFF9ADB2E}),
      Colorway('Copper', {ColorChannel.bottom: 0xFFC8703A}),
    ],
  ),
  LowPart(
    id: 'low_skirt_belt_plaid',
    slot: PartSlot.bottom,
    label: 'Plaid belt skirt with studs',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.045,
        length: 0.215,
        flare: 0.5,
        wave: 0.014,
        hug: 0.035,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.check, fade: 0),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.studs, LowSkirtSewn.cord},
      pleats: 24,
      folds: 0,
    ),
    own: const {
      ColorChannel.bottom: 0xFFB02430,
      ColorChannel.bottomTrim: 0xFF191719,
      ColorChannel.bottomMetal: 0xFFCDD0D8,
    },
    names: const {
      ColorChannel.bottomTrim: 'Check',
      ColorChannel.bottomMetal: 'Studs and chain',
    },
    colorways: const [
      Colorway('Acid', {
        ColorChannel.bottom: 0xFFA8D832,
        ColorChannel.bottomTrim: 0xFF20242A,
        ColorChannel.bottomMetal: 0xFFE8EAF0,
      }),
      Colorway('Grape soda', {
        ColorChannel.bottom: 0xFF7A3CC0,
        ColorChannel.bottomTrim: 0xFFF07AB8,
        ColorChannel.bottomMetal: 0xFFE8EAF0,
      }),
      Colorway('Highland', {
        ColorChannel.bottom: 0xFF2C6E58,
        ColorChannel.bottomTrim: 0xFFF0C040,
        ColorChannel.bottomMetal: 0xFFE6CF90,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_mini_dots',
    slot: PartSlot.bottom,
    label: 'Polka-dot mini',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.045,
        length: 0.285,
        flare: 0.02,
        ease: 0.009,
        fan: 0.08,
      ),
    ),
    paint: const LowSkirtPaint(
      print: LowSkirtCloth.dots,
      sewn: {LowSkirtSewn.ruched},
      folds: 0.15,
    ),
    own: const {
      ColorChannel.bottom: 0xFF222128,
      ColorChannel.bottomTrim: 0xFFF0E8DC,
    },
    names: const {ColorChannel.bottomTrim: 'Dots'},
    colorways: const [
      Colorway('Cherry', {
        ColorChannel.bottom: 0xFFD42038,
        ColorChannel.bottomTrim: 0xFFFFF0E0,
      }),
      Colorway('Lagoon', {
        ColorChannel.bottom: 0xFF20A0B0,
        ColorChannel.bottomTrim: 0xFFF8E060,
      }),
      Colorway('Bubblegum', {
        ColorChannel.bottom: 0xFFF59AC0,
        ColorChannel.bottomTrim: 0xFF6A2860,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_pleat_wide',
    slot: PartSlot.bottom,
    label: 'Wide-pleated mini',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.045, length: 0.23, flare: 0.48, wave: 0.024),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.twill, fade: 0.3),
      sewn: {LowSkirtSewn.band},
      pleats: 12,
      folds: 0,
    ),
    own: const {ColorChannel.bottom: 0xFFF2DF86},

    colorways: const [
      Colorway('Turquoise', {ColorChannel.bottom: 0xFF30C0B8}),
      Colorway('Berry', {ColorChannel.bottom: 0xFFB02868}),
      Colorway('Slate', {ColorChannel.bottom: 0xFF50607A}),
    ],
  ),
  LowPart(
    id: 'low_skirt_leather_fringe',
    slot: PartSlot.bottom,
    label: 'Leather mini with fringe',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.045,
        length: 0.3,
        flare: 0.1,
        soft: 0.004,
        fan: 0.35,
      ),
    ),
    paint: const LowSkirtPaint(
      sewn: {LowSkirtSewn.fringe},
      folds: 0.3,
      shine: 0.35,
    ),
    own: const {ColorChannel.bottom: 0xFF2A2729},

    colorways: const [
      Colorway('Tan', {ColorChannel.bottom: 0xFFB87840}),
      Colorway('Oxblood', {ColorChannel.bottom: 0xFF7E1F28}),
      Colorway('Teal', {ColorChannel.bottom: 0xFF1C7078}),
    ],
  ),
  LowPart(
    id: 'low_skirt_metallic_micro',
    slot: PartSlot.bottom,
    label: 'Metallic pleated micro',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.05,
        length: 0.22,
        flare: 0.55,
        wave: 0.014,
        hug: 0.045,
      ),
    ),
    paint: const LowSkirtPaint(
      sewn: {LowSkirtSewn.band},
      pleats: 24,
      folds: 0.3,
      shine: 0.9,
    ),
    own: const {ColorChannel.bottom: 0xFF1590C0},

    colorways: const [
      Colorway('Gold', {ColorChannel.bottom: 0xFFD8A830}),
      Colorway('Magenta', {ColorChannel.bottom: 0xFFD030A0}),
      Colorway('Silver', {ColorChannel.bottom: 0xFFA8B0BE}),
    ],
  ),
  LowPart(
    id: 'low_skirt_denim_pleat',
    slot: PartSlot.bottom,
    label: 'Pleated denim mini',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.048,
        length: 0.268,
        flare: 0.36,
        wave: 0.02,
        fan: 0.6,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(fade: 0.5, stitch: true),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.pockets},
      pleats: 12,
      pleatsFrom: 0.42,
      folds: 0,
    ),
    own: const {
      ColorChannel.bottom: 0xFF34507E,
      ColorChannel.bottomTrim: 0xFFD8A860,
      ColorChannel.bottomMetal: 0xFFC8CAD0,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Buttons',
    },
    colorways: const [
      Colorway('Washed black', {
        ColorChannel.bottom: 0xFF44454E,
        ColorChannel.bottomTrim: 0xFFC8CAD0,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
      Colorway('Rose', {
        ColorChannel.bottom: 0xFFD87890,
        ColorChannel.bottomTrim: 0xFFFFF0E0,
        ColorChannel.bottomMetal: 0xFFE8C878,
      }),
      Colorway('Olive', {
        ColorChannel.bottom: 0xFF6E7A3C,
        ColorChannel.bottomTrim: 0xFFF0C060,
        ColorChannel.bottomMetal: 0xFFD8B060,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_sequin_mini',
    slot: PartSlot.bottom,
    label: 'Sequin mini',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.048,
        length: 0.268,
        flare: 0.02,
        ease: 0.009,
        fan: 0.08,
      ),
    ),
    paint: const LowSkirtPaint(
      print: LowSkirtCloth.sequins,
      sewn: {},
      folds: 0.15,
    ),
    own: const {
      ColorChannel.bottom: 0xFFC8D4D8,
      ColorChannel.bottomTrim: 0xFF8FE0D8,
    },
    names: const {ColorChannel.bottomTrim: 'Glints'},
    colorways: const [
      Colorway('Ruby', {
        ColorChannel.bottom: 0xFFC02040,
        ColorChannel.bottomTrim: 0xFFFF90A0,
      }),
      Colorway('Peacock', {
        ColorChannel.bottom: 0xFF1870A0,
        ColorChannel.bottomTrim: 0xFF40E0A0,
      }),
      Colorway('Gold', {
        ColorChannel.bottom: 0xFFD8A038,
        ColorChannel.bottomTrim: 0xFFFFF0A0,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_cutout_ruffle',
    slot: PartSlot.bottom,
    label: 'Side cut-out mini with a ruffle',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.045,
        length: 0.25,
        flare: 0.05,
        tiers: [0.75],
        ruffle: 0.03,
        fan: 0.4,
      ),
    ),
    paint: const LowSkirtPaint(
      sewn: {LowSkirtSewn.cutouts},
      folds: 0.55,
      grey: 0.9,
    ),
    own: const {ColorChannel.bottom: 0xFF2A2930},

    colorways: const [
      Colorway('Flame', {ColorChannel.bottom: 0xFFF0502A}),
      Colorway('Mint', {ColorChannel.bottom: 0xFF78D8B0}),
      Colorway('Indigo', {ColorChannel.bottom: 0xFF4038A0}),
    ],
  ),
  LowPart(
    id: 'low_skirt_mini_tight',
    slot: PartSlot.bottom,
    label: 'Low tight mini',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.046,
        length: 0.276,
        flare: 0.02,
        ease: 0.009,
        fan: 0.08,
      ),
    ),
    paint: const LowSkirtPaint(sewn: {}, folds: 0.2),
    own: const {ColorChannel.bottom: 0xFFD8142A},

    colorways: const [
      Colorway('Navy', {ColorChannel.bottom: 0xFF262C48}),
      Colorway('Marigold', {ColorChannel.bottom: 0xFFF0A020}),
      Colorway('Aqua', {ColorChannel.bottom: 0xFF48C8D0}),
    ],
  ),
  LowPart(
    id: 'low_skirt_leather_laced',
    slot: PartSlot.bottom,
    label: 'Laced leather mini',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.048,
        length: 0.268,
        flare: 0.02,
        ease: 0.009,
        fan: 0.08,
      ),
    ),
    paint: const LowSkirtPaint(
      sewn: {LowSkirtSewn.lacing, LowSkirtSewn.zip},
      folds: 0.25,
      shine: 0.55,
    ),
    own: const {
      ColorChannel.bottom: 0xFF2C2B2F,
      ColorChannel.bottomTrim: 0xFF18171A,
      ColorChannel.bottomMetal: 0xFFC8CAD2,
    },
    names: const {
      ColorChannel.bottomTrim: 'Laces',
      ColorChannel.bottomMetal: 'Eyelets and zip',
    },
    colorways: const [
      Colorway('Cherry', {
        ColorChannel.bottom: 0xFFA81C30,
        ColorChannel.bottomTrim: 0xFFF0E8E0,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
      Colorway('Cream', {
        ColorChannel.bottom: 0xFFEADFC8,
        ColorChannel.bottomTrim: 0xFF7A4A28,
        ColorChannel.bottomMetal: 0xFFD8B060,
      }),
      Colorway('Emerald', {
        ColorChannel.bottom: 0xFF187858,
        ColorChannel.bottomTrim: 0xFF101814,
        ColorChannel.bottomMetal: 0xFFE0C878,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_moto_laced',
    slot: PartSlot.bottom,
    label: 'Laced racing mini',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.048,
        length: 0.268,
        flare: 0.02,
        ease: 0.009,
        fan: 0.08,
      ),
    ),
    paint: const LowSkirtPaint(
      sewn: {LowSkirtSewn.lacing, LowSkirtSewn.flashes},
      folds: 0.2,
      shine: 0.35,
    ),
    own: const {
      ColorChannel.bottom: 0xFF222226,
      ColorChannel.bottomTrim: 0xFFF2D21E,
      ColorChannel.bottomMetal: 0xFFD0D2DA,
    },
    names: const {
      ColorChannel.bottomTrim: 'Flashes and laces',
      ColorChannel.bottomMetal: 'Eyelets',
    },
    colorways: const [
      Colorway('Blue flash', {
        ColorChannel.bottom: 0xFFF0F0F0,
        ColorChannel.bottomTrim: 0xFF2060E0,
        ColorChannel.bottomMetal: 0xFFD0D2DA,
      }),
      Colorway('Pink flash', {
        ColorChannel.bottom: 0xFF2A2040,
        ColorChannel.bottomTrim: 0xFFFF58A8,
        ColorChannel.bottomMetal: 0xFFD0D2DA,
      }),
      Colorway('Orange flash', {
        ColorChannel.bottom: 0xFF34464E,
        ColorChannel.bottomTrim: 0xFFFF7820,
        ColorChannel.bottomMetal: 0xFFD0D2DA,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_stripe_bows',
    slot: PartSlot.bottom,
    label: 'Striped ruffle skirt with bows',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.048,
        length: 0.217,
        flare: 0.5,
        wave: 0.016,
        hug: 0.035,
      ),
    ),
    paint: const LowSkirtPaint(
      print: LowSkirtCloth.stripes,
      sewn: {LowSkirtSewn.band, LowSkirtSewn.bows, LowSkirtSewn.gathers},
      folds: 0.7,
    ),
    own: const {
      ColorChannel.bottom: 0xFFFAF6FA,
      ColorChannel.bottomTrim: 0xFFEDB8D8,
      ColorChannel.bottomMetal: 0xFF3A3A44,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stripes',
      ColorChannel.bottomMetal: 'Bows',
    },
    colorways: const [
      Colorway('Peppermint', {
        ColorChannel.bottom: 0xFFF8FBF6,
        ColorChannel.bottomTrim: 0xFF5CCB9A,
        ColorChannel.bottomMetal: 0xFFD83048,
      }),
      Colorway('Lemonade', {
        ColorChannel.bottom: 0xFFFFF6D0,
        ColorChannel.bottomTrim: 0xFFF6C838,
        ColorChannel.bottomMetal: 0xFF3868C8,
      }),
      Colorway('Night', {
        ColorChannel.bottom: 0xFF34305A,
        ColorChannel.bottomTrim: 0xFF7A70C8,
        ColorChannel.bottomMetal: 0xFFF0A0C8,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_herringbone',
    slot: PartSlot.bottom,
    label: 'Herringbone skirt with flowers',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.045,
        length: 0.285,
        flare: 0.3,
        wave: 0.02,
        hug: 0.06,
      ),
    ),
    paint: const LowSkirtPaint(
      print: LowSkirtCloth.herringbone,
      sewn: {LowSkirtSewn.band, LowSkirtSewn.yoke, LowSkirtSewn.motifs},
      pleats: 12,
      pleatsFrom: 0.38,
      folds: 0,
    ),
    own: const {
      ColorChannel.bottom: 0xFF34363E,
      ColorChannel.bottomTrim: 0xFFC8CAD2,
      ColorChannel.bottomMetal: 0xFF8C84B8,
    },
    names: const {
      ColorChannel.bottomTrim: 'Weave',
      ColorChannel.bottomMetal: 'Flowers',
    },
    colorways: const [
      Colorway('Moss', {
        ColorChannel.bottom: 0xFF3C4A2C,
        ColorChannel.bottomTrim: 0xFFB8C088,
        ColorChannel.bottomMetal: 0xFFE89048,
      }),
      Colorway('Plum', {
        ColorChannel.bottom: 0xFF4A2448,
        ColorChannel.bottomTrim: 0xFFD8A0C8,
        ColorChannel.bottomMetal: 0xFF70D0C8,
      }),
      Colorway('Rust', {
        ColorChannel.bottom: 0xFF7A3420,
        ColorChannel.bottomTrim: 0xFFF0C090,
        ColorChannel.bottomMetal: 0xFF48A0A8,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_sheer',
    slot: PartSlot.bottom,
    label: 'Sheer ruffle skirt',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.05,
        length: 0.227,
        flare: 0.5,
        soft: 0.02,
        hug: 0.03,
      ),
    ),
    paint: const LowSkirtPaint(
      print: LowSkirtCloth.sheer,
      sewn: {LowSkirtSewn.band, LowSkirtSewn.edge, LowSkirtSewn.gathers},
      folds: 0.6,
    ),
    own: const {
      ColorChannel.bottom: 0xFF141216,
      ColorChannel.bottomTrim: 0xFF9A6A58,
    },
    names: const {ColorChannel.bottomTrim: 'Showing through'},
    colorways: const [
      Colorway('Plum', {
        ColorChannel.bottom: 0xFF4A1850,
        ColorChannel.bottomTrim: 0xFFC07890,
      }),
      Colorway('Sea', {
        ColorChannel.bottom: 0xFF0E4A5C,
        ColorChannel.bottomTrim: 0xFF78B8A8,
      }),
      Colorway('Scarlet', {
        ColorChannel.bottom: 0xFF8A1020,
        ColorChannel.bottomTrim: 0xFFE09078,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_floral_ruffle',
    slot: PartSlot.bottom,
    label: 'Floral ruffle skirt',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.05,
        length: 0.23,
        flare: 0.5,
        wave: 0.016,
        hug: 0.04,
      ),
    ),
    paint: const LowSkirtPaint(
      print: LowSkirtCloth.floral,
      sewn: {LowSkirtSewn.band, LowSkirtSewn.gathers},
      folds: 0.6,
    ),
    own: const {
      ColorChannel.bottom: 0xFFF4F6FC,
      ColorChannel.bottomTrim: 0xFFF0649C,
      ColorChannel.bottomMetal: 0xFF7DB070,
    },
    names: const {
      ColorChannel.bottomTrim: 'Flowers',
      ColorChannel.bottomMetal: 'Leaves',
    },
    colorways: const [
      Colorway('Tropic', {
        ColorChannel.bottom: 0xFF18485A,
        ColorChannel.bottomTrim: 0xFFFF8848,
        ColorChannel.bottomMetal: 0xFF48C890,
      }),
      Colorway('Butter', {
        ColorChannel.bottom: 0xFFFBE9A8,
        ColorChannel.bottomTrim: 0xFF7A60D0,
        ColorChannel.bottomMetal: 0xFF4E9A60,
      }),
      Colorway('Ink', {
        ColorChannel.bottom: 0xFF26222E,
        ColorChannel.bottomTrim: 0xFFE84860,
        ColorChannel.bottomMetal: 0xFF5A9A80,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_floral_swing',
    slot: PartSlot.bottom,
    label: 'Floral swing skirt',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.055, length: 0.33, flare: 0.3, soft: 0.016),
    ),
    paint: const LowSkirtPaint(
      print: LowSkirtCloth.floral,
      sewn: {LowSkirtSewn.band},
      folds: 0.8,
    ),
    own: const {
      ColorChannel.bottom: 0xFFEADCC0,
      ColorChannel.bottomTrim: 0xFFB84A3C,
      ColorChannel.bottomMetal: 0xFF5E7A4A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Flowers',
      ColorChannel.bottomMetal: 'Leaves',
    },
    colorways: const [
      Colorway('Blue garden', {
        ColorChannel.bottom: 0xFFC8DCF4,
        ColorChannel.bottomTrim: 0xFF2E50B8,
        ColorChannel.bottomMetal: 0xFF3E8A78,
      }),
      Colorway('Hothouse', {
        ColorChannel.bottom: 0xFF2C5A3C,
        ColorChannel.bottomTrim: 0xFFF8A0B8,
        ColorChannel.bottomMetal: 0xFFA8D060,
      }),
      Colorway('Tangerine', {
        ColorChannel.bottom: 0xFFF29A4C,
        ColorChannel.bottomTrim: 0xFFFFF4E0,
        ColorChannel.bottomMetal: 0xFF8A3A60,
      }),
    ],
  ),
  LowPart(
    id: 'low_dress_pinafore',
    slot: PartSlot.bottom,
    label: 'Pinafore dress, double buttons',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.1, length: 0.33, flare: 0.27, wave: 0.016),
      bib: true,
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.twill, fade: 0.15),
      sewn: {LowSkirtSewn.pairs},
      pleats: 16,
      folds: 0,
      grey: 0.7,
      bodice: LowTopLine.square,
    ),
    own: const {
      ColorChannel.bottom: 0xFF232227,
      ColorChannel.bottomMetal: 0xFFE2D2A4,
    },
    names: const {ColorChannel.bottomMetal: 'Buttons'},
    colorways: const [
      Colorway('Wine and gold', {
        ColorChannel.bottom: 0xFF7A1A34,
        ColorChannel.bottomMetal: 0xFFF0C050,
      }),
      Colorway('Peacock', {
        ColorChannel.bottom: 0xFF0F6E78,
        ColorChannel.bottomMetal: 0xFFFFD9A8,
      }),
      Colorway('Violet and silver', {
        ColorChannel.bottom: 0xFF6A50B8,
        ColorChannel.bottomMetal: 0xFFE4E8F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_dress_dots',
    slot: PartSlot.bottom,
    label: 'Dotted halter dress, two frills',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.05,
        length: 0.29,
        flare: 0.26,
        tiers: [0.1, 0.55],
        ruffle: 0.022,
      ),
      bib: true,
    ),
    paint: const LowSkirtPaint(
      sewn: {LowSkirtSewn.lace, LowSkirtSewn.chestBow},
      print: LowSkirtCloth.dots,
      folds: 0.6,
      bodice: LowTopLine.halter,
    ),
    own: const {
      ColorChannel.bottom: 0xFFF58AB8,
      ColorChannel.bottomTrim: 0xFF1D1C21,
    },
    names: const {ColorChannel.bottomTrim: 'Dots, bow and lace'},
    colorways: const [
      Colorway('Red and white', {
        ColorChannel.bottom: 0xFFD0202E,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
      }),
      Colorway('Aqua and navy', {
        ColorChannel.bottom: 0xFF7CDCDC,
        ColorChannel.bottomTrim: 0xFF1E2A5C,
      }),
      Colorway('Black and lime', {
        ColorChannel.bottom: 0xFF26252B,
        ColorChannel.bottomTrim: 0xFFC4F03C,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_kilt',
    slot: PartSlot.bottom,
    label: 'Long pleated plaid skirt, apron front',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.045,
        length: 0.44,
        flare: 0.3,
        wave: 0.02,
        hug: 0.05,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.check, fade: 0),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.apron},
      pleats: 20,
      pleatsFrom: 0.2,
      folds: 0,
    ),
    own: const {
      ColorChannel.bottom: 0xFF8A7A70,
      ColorChannel.bottomTrim: 0xFFB02838,
      ColorChannel.bottomMetal: 0xFF2A2628,
    },
    names: const {
      ColorChannel.bottomTrim: 'First check',
      ColorChannel.bottomMetal: 'Second check',
    },
    colorways: const [
      Colorway('Yellow and black', {
        ColorChannel.bottom: 0xFFF2C82E,
        ColorChannel.bottomTrim: 0xFF1E1E22,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Pink and green', {
        ColorChannel.bottom: 0xFFF9A8C8,
        ColorChannel.bottomTrim: 0xFF1F7A4C,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Blue and orange', {
        ColorChannel.bottom: 0xFF28408A,
        ColorChannel.bottomTrim: 0xFFFF8A2B,
        ColorChannel.bottomMetal: 0xFFBFE4F4,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_bow',
    slot: PartSlot.bottom,
    label: 'Banded lace skirt, big bow',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.045, length: 0.33, flare: 0.34, soft: 0.016),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.twill, fade: 0),
      sewn: {
        LowSkirtSewn.band,
        LowSkirtSewn.bands,
        LowSkirtSewn.bigBow,
        LowSkirtSewn.gathers,
      },
      folds: 0.6,
    ),
    own: const {
      ColorChannel.bottom: 0xFFFBEFE2,
      ColorChannel.bottomTrim: 0xFFF7B49A,
      ColorChannel.bottomMetal: 0xFFF04A24,
    },
    names: const {
      ColorChannel.bottomTrim: 'Bands',
      ColorChannel.bottomMetal: 'Bow',
    },
    colorways: const [
      Colorway('Mint and grape', {
        ColorChannel.bottom: 0xFFE4FBF0,
        ColorChannel.bottomTrim: 0xFF8FE0BE,
        ColorChannel.bottomMetal: 0xFF6A3AA0,
      }),
      Colorway('Lemon and sky', {
        ColorChannel.bottom: 0xFFFFF8D0,
        ColorChannel.bottomTrim: 0xFFFFE05A,
        ColorChannel.bottomMetal: 0xFF2F7AE0,
      }),
      Colorway('Black and pink', {
        ColorChannel.bottom: 0xFF2E2C34,
        ColorChannel.bottomTrim: 0xFF6A4A5E,
        ColorChannel.bottomMetal: 0xFFFF5BA8,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_full',
    slot: PartSlot.bottom,
    label: 'Long full skirt',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.05, length: 0.74, flare: 0.34, soft: 0.024),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.twill, fade: 0.1),
      sewn: {LowSkirtSewn.band},
      folds: 1,
      grey: 0.6,
    ),
    own: const {ColorChannel.bottom: 0xFF232227},
    names: const {},
    colorways: const [
      Colorway('Emerald', {ColorChannel.bottom: 0xFF0F6E50}),
      Colorway('Tangerine', {ColorChannel.bottom: 0xFFF0762A}),
      Colorway('Orchid', {ColorChannel.bottom: 0xFFB058C8}),
    ],
  ),
  LowPart(
    id: 'low_dress_draped',
    slot: PartSlot.bottom,
    label: 'Draped dress, one shoulder',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.075, length: 0.4, flare: 0.3, soft: 0.02),
      bib: true,
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.jersey, fade: 0),
      sewn: {LowSkirtSewn.drape},
      folds: 0.35,
      bodice: LowTopLine.oneShoulder,
    ),
    own: const {ColorChannel.bottom: 0xFFF4E690},
    names: const {},
    colorways: const [
      Colorway('Flamingo', {ColorChannel.bottom: 0xFFFF7A9A}),
      Colorway('Jade', {ColorChannel.bottom: 0xFF2FA888}),
      Colorway('Midnight', {ColorChannel.bottom: 0xFF28285E}),
      Colorway('Lavender', {ColorChannel.bottom: 0xFFC2B0EA}),
    ],
  ),
];
