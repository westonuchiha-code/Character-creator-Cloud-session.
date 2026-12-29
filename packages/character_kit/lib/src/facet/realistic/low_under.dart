// The low-poly figures' underwear, from the owner's photos: painted on the
// body's own skin (`ps2_under_paint.dart`), so it fits however the body's
// sliders stand; loose boxers are cut as shorts are. Worn under
// everything, and seen where nothing is worn over it.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

final lowUnderwear = <LowPart>[
  LowPart(
    id: 'low_under_trunks',
    slot: PartSlot.underpants,
    label: 'Trunks',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(high: 0.012, band: 0.026, leg: 0.052),
    ),
    own: const {
      ColorChannel.underpants: 0xFF2B2C33,
      ColorChannel.underpantsTrim: 0xFF3A3C46,
    },
    names: const {ColorChannel.underpantsTrim: 'Waistband'},
    colorways: const [
      Colorway('Tangerine and navy', {
        ColorChannel.underpants: 0xFFF07A22,
        ColorChannel.underpantsTrim: 0xFF1E2A5A,
      }),
      Colorway('Lagoon and lime', {
        ColorChannel.underpants: 0xFF12858A,
        ColorChannel.underpantsTrim: 0xFFC6E84A,
      }),
      Colorway('Plum and peach', {
        ColorChannel.underpants: 0xFF5B2A55,
        ColorChannel.underpantsTrim: 0xFFF6A97E,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_boxer_briefs',
    slot: PartSlot.underpants,
    label: 'Boxer briefs, fly seam',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(high: 0.018, band: 0.03, leg: 0.125, fly: true),
    ),
    own: const {
      ColorChannel.underpants: 0xFF7C7F84,
      ColorChannel.underpantsTrim: 0xFF23242A,
    },
    names: const {ColorChannel.underpantsTrim: 'Waistband'},
    colorways: const [
      Colorway('Moss and mustard', {
        ColorChannel.underpants: 0xFF5F7340,
        ColorChannel.underpantsTrim: 0xFFE8B93A,
      }),
      Colorway('Brick and ice', {
        ColorChannel.underpants: 0xFFA8432E,
        ColorChannel.underpantsTrim: 0xFFBFE3EA,
      }),
      Colorway('Violet and mint', {
        ColorChannel.underpants: 0xFF5A46A0,
        ColorChannel.underpantsTrim: 0xFFA6E6C8,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_boxers_plaid',
    slot: PartSlot.underpants,
    label: 'Plaid boxers',
    cut: LowBottomCut(LowLegCuts.boxers, rise: 0.02, close: false),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.check,
        waist: LowWaist.elastic,
        folds: 0.8,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFFA82832,
      ColorChannel.underpantsTrim: 0xFF1F5A46,
      ColorChannel.underpantsPrint: 0xFFF0E2B8,
    },
    names: const {
      ColorChannel.underpantsTrim: 'Plaid',
      ColorChannel.underpantsPrint: 'Plaid lines',
    },
    colorways: const [
      Colorway('Navy and gold', {
        ColorChannel.underpants: 0xFF24386E,
        ColorChannel.underpantsTrim: 0xFF0E1A38,
        ColorChannel.underpantsPrint: 0xFFE8C766,
      }),
      Colorway('Teal and black', {
        ColorChannel.underpants: 0xFF1E6E72,
        ColorChannel.underpantsTrim: 0xFF10302F,
        ColorChannel.underpantsPrint: 0xFF7FD0C0,
      }),
      Colorway('Orchid and lime', {
        ColorChannel.underpants: 0xFFB05AA8,
        ColorChannel.underpantsTrim: 0xFF4A2560,
        ColorChannel.underpantsPrint: 0xFFC9EC5A,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_boxers_jersey',
    slot: PartSlot.underpants,
    label: 'Jersey boxers',
    cut: LowBottomCut(LowLegCuts.boxers, rise: 0.02, close: false),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        sewn: {LowSewn.band},
        waist: LowWaist.elastic,
        folds: 0.8,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFFDCDCD8,
      ColorChannel.underpantsTrim: 0xFFF6F6F4,
    },
    names: const {ColorChannel.underpantsTrim: 'Waistband'},
    colorways: const [
      Colorway('Butter and sky', {
        ColorChannel.underpants: 0xFFF4DC86,
        ColorChannel.underpantsTrim: 0xFF5FA8DC,
      }),
      Colorway('Coral and cream', {
        ColorChannel.underpants: 0xFFF0705C,
        ColorChannel.underpantsTrim: 0xFFFBEBCF,
      }),
      Colorway('Ink and pink', {
        ColorChannel.underpants: 0xFF28304E,
        ColorChannel.underpantsTrim: 0xFFF48AB4,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_lace_trim',
    slot: PartSlot.underpants,
    label: 'Briefs, lace edges',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        high: 0.0,
        side: -0.035,
        waist: LowEdge.lace,
        edge: LowEdge.lace,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFFF0D8D6,
      ColorChannel.underpantsTrim: 0xFFF6E6E2,
    },
    names: const {ColorChannel.underpantsTrim: 'Lace'},
    colorways: const [
      Colorway('Mint and rust', {
        ColorChannel.underpants: 0xFFA8E0C4,
        ColorChannel.underpantsTrim: 0xFFC0573A,
      }),
      Colorway('Sky and lemon', {
        ColorChannel.underpants: 0xFF8CC4EA,
        ColorChannel.underpantsTrim: 0xFFF6EE8C,
      }),
      Colorway('Aubergine and rose', {
        ColorChannel.underpants: 0xFF4A2348,
        ColorChannel.underpantsTrim: 0xFFEE8FA8,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_berries',
    slot: PartSlot.underpants,
    label: 'Berry print briefs, lace edges',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        stuff: LowStuff.berries,
        high: 0.022,
        side: -0.05,
        front: 0.94,
        waist: LowEdge.lace,
        edge: LowEdge.lace,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFF23212A,
      ColorChannel.underpantsTrim: 0xFF1A1920,
      ColorChannel.underpantsPrint: 0xFFD32638,
    },
    names: const {
      ColorChannel.underpantsTrim: 'Lace',
      ColorChannel.underpantsPrint: 'Berries',
    },
    colorways: const [
      Colorway('Cream and blueberry', {
        ColorChannel.underpants: 0xFFF6ECD2,
        ColorChannel.underpantsTrim: 0xFFE08A3C,
        ColorChannel.underpantsPrint: 0xFF3C4FA8,
      }),
      Colorway('Mint and cherry', {
        ColorChannel.underpants: 0xFFA9E2CC,
        ColorChannel.underpantsTrim: 0xFFF6F4EC,
        ColorChannel.underpantsPrint: 0xFFC41E3A,
      }),
      Colorway('Lilac and orange', {
        ColorChannel.underpants: 0xFFB8A2E6,
        ColorChannel.underpantsTrim: 0xFF5A3C98,
        ColorChannel.underpantsPrint: 0xFFF2822A,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_ribbed_high',
    slot: PartSlot.underpants,
    label: 'Ribbed high-waist briefs',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        stuff: LowStuff.ribbed,
        high: 0.092,
        side: -0.035,
        edge: LowEdge.bound,
        band: 0.02,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFFC79A74,
      ColorChannel.underpantsTrim: 0xFFBD8F69,
    },
    names: const {ColorChannel.underpantsTrim: 'Waistband'},
    colorways: const [
      Colorway('Olive and apricot', {
        ColorChannel.underpants: 0xFF7A8440,
        ColorChannel.underpantsTrim: 0xFFF4B27A,
      }),
      Colorway('Cobalt and ice', {
        ColorChannel.underpants: 0xFF2F52B8,
        ColorChannel.underpantsTrim: 0xFFBCD8F4,
      }),
      Colorway('Raspberry and sand', {
        ColorChannel.underpants: 0xFFB82A5C,
        ColorChannel.underpantsTrim: 0xFFEED6B0,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_full',
    slot: PartSlot.underpants,
    label: 'Full briefs',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(high: 0.034, side: -0.045, front: 0.76),
    ),
    own: const {ColorChannel.underpants: 0xFFF0CDD4},
    colorways: const [
      Colorway('Cloud', {ColorChannel.underpants: 0xFFEEF0F2}),
      Colorway('Sage', {ColorChannel.underpants: 0xFF9DBB9A}),
      Colorway('Marigold', {ColorChannel.underpants: 0xFFF2AE2E}),
      Colorway('Midnight', {ColorChannel.underpants: 0xFF272E56}),
    ],
  ),
  LowPart(
    id: 'low_under_everyday',
    slot: PartSlot.underpants,
    label: 'Everyday briefs',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        high: 0.016,
        dip: 0.03,
        band: 0.008,
        side: -0.03,
        front: 0.72,
        curved: true,
      ),
    ),
    own: const {ColorChannel.underpants: 0xFFF2F2F0},
    colorways: const [
      Colorway('Beige', {ColorChannel.underpants: 0xFFE2C6B4}),
      Colorway('Dove', {ColorChannel.underpants: 0xFFB9BCC4}),
      Colorway('Black', {ColorChannel.underpants: 0xFF2A2A30}),
      Colorway('Blush', {ColorChannel.underpants: 0xFFF0CDD4}),
    ],
  ),
  LowPart(
    id: 'low_under_band_shorts',
    slot: PartSlot.underpants,
    label: 'Boyshorts, wide band',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(high: 0.03, band: 0.04, dip: 0.012, leg: 0.02),
    ),
    own: const {
      ColorChannel.underpants: 0xFFB49AE4,
      ColorChannel.underpantsTrim: 0xFFA486DC,
    },
    names: const {ColorChannel.underpantsTrim: 'Waistband'},
    colorways: const [
      Colorway('Red and black', {
        ColorChannel.underpants: 0xFFB01E30,
        ColorChannel.underpantsTrim: 0xFF1E1C22,
      }),
      Colorway('Lime and grape', {
        ColorChannel.underpants: 0xFFB8E04A,
        ColorChannel.underpantsTrim: 0xFF5A3292,
      }),
      Colorway('Aqua and coral', {
        ColorChannel.underpants: 0xFF4EC4C8,
        ColorChannel.underpantsTrim: 0xFFF4705E,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_lace_shorts',
    slot: PartSlot.underpants,
    label: 'Lace boyshorts',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        stuff: LowStuff.lace,
        high: 0.004,
        dip: 0.022,
        side: -0.085,
        front: 1.08,
        waist: LowEdge.lace,
        edge: LowEdge.lace,
        bow: true,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFFB81428,
      ColorChannel.underpantsTrim: 0xFFC41A30,
    },
    names: const {ColorChannel.underpantsTrim: 'Edges'},
    colorways: const [
      Colorway('Emerald and gold', {
        ColorChannel.underpants: 0xFF14785A,
        ColorChannel.underpantsTrim: 0xFFE4B848,
      }),
      Colorway('Peach and plum', {
        ColorChannel.underpants: 0xFFF4B090,
        ColorChannel.underpantsTrim: 0xFF7A2A58,
      }),
      Colorway('Royal and sky', {
        ColorChannel.underpants: 0xFF3044A4,
        ColorChannel.underpantsTrim: 0xFF8CC8F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_lace_hipster',
    slot: PartSlot.underpants,
    label: 'Lace hipsters, deep waist',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        stuff: LowStuff.lace,
        high: 0.012,
        side: -0.06,
        front: 0.83,
        band: 0.03,
        edge: LowEdge.lace,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFF6E86C4,
      ColorChannel.underpantsTrim: 0xFF7C94D0,
    },
    names: const {ColorChannel.underpantsTrim: 'Waistband'},
    colorways: const [
      Colorway('Sand and teal', {
        ColorChannel.underpants: 0xFFE2C8A0,
        ColorChannel.underpantsTrim: 0xFF1E7A7C,
      }),
      Colorway('Rose and wine', {
        ColorChannel.underpants: 0xFFE88AA0,
        ColorChannel.underpantsTrim: 0xFF7A1C38,
      }),
      Colorway('Lime and white', {
        ColorChannel.underpants: 0xFFA8D04C,
        ColorChannel.underpantsTrim: 0xFFF4F6EC,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_low_lace',
    slot: PartSlot.underpants,
    label: 'Low briefs, lace edges',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        high: -0.02,
        dip: 0.014,
        side: -0.04,
        front: 0.65,
        back: 1.02,
        waist: LowEdge.lace,
        edge: LowEdge.lace,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFF26262C,
      ColorChannel.underpantsTrim: 0xFF34343C,
    },
    names: const {ColorChannel.underpantsTrim: 'Lace'},
    colorways: const [
      Colorway('Turquoise and pink', {
        ColorChannel.underpants: 0xFF28B4B4,
        ColorChannel.underpantsTrim: 0xFFF46CA8,
      }),
      Colorway('Honey and brown', {
        ColorChannel.underpants: 0xFFEEB450,
        ColorChannel.underpantsTrim: 0xFF6E3E22,
      }),
      Colorway('Pearl and lavender', {
        ColorChannel.underpants: 0xFFECE8E2,
        ColorChannel.underpantsTrim: 0xFFA48CDC,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_leopard',
    slot: PartSlot.underpants,
    label: 'Leopard briefs, lace edges',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        stuff: LowStuff.leopard,
        high: 0.03,
        side: -0.05,
        front: 0.86,
        waist: LowEdge.lace,
        edge: LowEdge.lace,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFFC99A5C,
      ColorChannel.underpantsTrim: 0xFF1E1B1C,
      ColorChannel.underpantsPrint: 0xFF2A2020,
    },
    names: const {
      ColorChannel.underpantsTrim: 'Lace',
      ColorChannel.underpantsPrint: 'Spots',
    },
    colorways: const [
      Colorway('Pink and plum', {
        ColorChannel.underpants: 0xFFF28CB8,
        ColorChannel.underpantsTrim: 0xFF4A1C44,
        ColorChannel.underpantsPrint: 0xFF6A2058,
      }),
      Colorway('Snow and ink', {
        ColorChannel.underpants: 0xFFE8EAEE,
        ColorChannel.underpantsTrim: 0xFF2A3050,
        ColorChannel.underpantsPrint: 0xFF3A4474,
      }),
      Colorway('Lime and teal', {
        ColorChannel.underpants: 0xFFC4E456,
        ColorChannel.underpantsTrim: 0xFF0E5A5C,
        ColorChannel.underpantsPrint: 0xFF14696A,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_lace_full',
    slot: PartSlot.underpants,
    label: 'Full lace briefs',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        stuff: LowStuff.lace,
        high: 0.036,
        side: -0.05,
        front: 0.76,
        back: 1.14,
        waist: LowEdge.lace,
        edge: LowEdge.bound,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFF303036,
      ColorChannel.underpantsTrim: 0xFF1E1E24,
    },
    names: const {ColorChannel.underpantsTrim: 'Edges'},
    colorways: const [
      Colorway('Ivory and gold', {
        ColorChannel.underpants: 0xFFF2EAD8,
        ColorChannel.underpantsTrim: 0xFFD8A840,
      }),
      Colorway('Fuchsia and navy', {
        ColorChannel.underpants: 0xFFD83A8C,
        ColorChannel.underpantsTrim: 0xFF1E2454,
      }),
      Colorway('Forest and mint', {
        ColorChannel.underpants: 0xFF1E5A40,
        ColorChannel.underpantsTrim: 0xFFA8E8C8,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_lace_sides',
    slot: PartSlot.underpants,
    label: 'Smooth front, lace sides',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        high: 0.05,
        side: -0.075,
        front: 1.08,
        sides: true,
        edge: LowEdge.lace,
        bow: true,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFFBFA39E,
      ColorChannel.underpantsTrim: 0xFFCDB4AE,
    },
    names: const {ColorChannel.underpantsTrim: 'Lace'},
    colorways: const [
      Colorway('Navy and copper', {
        ColorChannel.underpants: 0xFF28346A,
        ColorChannel.underpantsTrim: 0xFFD07E4A,
      }),
      Colorway('Mint and violet', {
        ColorChannel.underpants: 0xFFA2DCC0,
        ColorChannel.underpantsTrim: 0xFF7A5CC0,
      }),
      Colorway('Scarlet and blush', {
        ColorChannel.underpants: 0xFFC82C34,
        ColorChannel.underpantsTrim: 0xFFF4B8B4,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_v_waist',
    slot: PartSlot.underpants,
    label: 'V-waist briefs',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        high: 0.03,
        dip: 0.066,
        side: -0.02,
        front: 0.68,
        back: 1.02,
        waist: LowEdge.lace,
        edge: LowEdge.bound,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFFF0609A,
      ColorChannel.underpantsTrim: 0xFFE8488A,
    },
    names: const {ColorChannel.underpantsTrim: 'Lace'},
    colorways: const [
      Colorway('Teal and lemon', {
        ColorChannel.underpants: 0xFF168A8C,
        ColorChannel.underpantsTrim: 0xFFF6EC7A,
      }),
      Colorway('Violet and orange', {
        ColorChannel.underpants: 0xFF6A48B4,
        ColorChannel.underpantsTrim: 0xFFF6923A,
      }),
      Colorway('White and sky', {
        ColorChannel.underpants: 0xFFF2F4F6,
        ColorChannel.underpantsTrim: 0xFF7CB8E8,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_striped',
    slot: PartSlot.underpants,
    label: 'Striped briefs, lace edges',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        stuff: LowStuff.stripes,
        high: 0.008,
        side: -0.045,
        waist: LowEdge.lace,
        edge: LowEdge.lace,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFFF8EEF0,
      ColorChannel.underpantsTrim: 0xFFF2A2B4,
      ColorChannel.underpantsPrint: 0xFFF4B0BE,
    },
    names: const {
      ColorChannel.underpantsTrim: 'Lace',
      ColorChannel.underpantsPrint: 'Stripes',
    },
    colorways: const [
      Colorway('Lemon and teal', {
        ColorChannel.underpants: 0xFFF8F0B0,
        ColorChannel.underpantsTrim: 0xFF148084,
        ColorChannel.underpantsPrint: 0xFF1E9498,
      }),
      Colorway('Sky and red', {
        ColorChannel.underpants: 0xFFDCECF8,
        ColorChannel.underpantsTrim: 0xFFD8343C,
        ColorChannel.underpantsPrint: 0xFF4C8CD0,
      }),
      Colorway('Black and lilac', {
        ColorChannel.underpants: 0xFF2A2832,
        ColorChannel.underpantsTrim: 0xFFC4A8F0,
        ColorChannel.underpantsPrint: 0xFF8A6CC8,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_floral',
    slot: PartSlot.underpants,
    label: 'Floral briefs, lace sides',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        stuff: LowStuff.flowers,
        high: 0.062,
        side: -0.065,
        front: 0.90,
        sides: true,
        edge: LowEdge.bound,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFFF4F0EA,
      ColorChannel.underpantsTrim: 0xFFEFE9E2,
      ColorChannel.underpantsPrint: 0xFFD8708C,
    },
    names: const {
      ColorChannel.underpantsTrim: 'Lace',
      ColorChannel.underpantsPrint: 'Flowers',
    },
    colorways: const [
      Colorway('Navy garden', {
        ColorChannel.underpants: 0xFF26305C,
        ColorChannel.underpantsTrim: 0xFF4A5AA0,
        ColorChannel.underpantsPrint: 0xFFF4A64A,
      }),
      Colorway('Butter and blue', {
        ColorChannel.underpants: 0xFFF6E6A4,
        ColorChannel.underpantsTrim: 0xFFF8F2DC,
        ColorChannel.underpantsPrint: 0xFF4C78C8,
      }),
      Colorway('Mint and coral', {
        ColorChannel.underpants: 0xFFB6E4CE,
        ColorChannel.underpantsTrim: 0xFFE8F6EE,
        ColorChannel.underpantsPrint: 0xFFF0645A,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_bikini',
    slot: PartSlot.underpants,
    label: 'Smooth briefs, small bow',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(
        high: -0.006,
        side: -0.03,
        front: 0.68,
        back: 1.14,
        bow: true,
      ),
    ),
    own: const {
      ColorChannel.underpants: 0xFF222228,
      ColorChannel.underpantsTrim: 0xFF4A4A54,
    },
    names: const {ColorChannel.underpantsTrim: 'Bow'},
    colorways: const [
      Colorway('Dusty pink', {
        ColorChannel.underpants: 0xFFDCA6A8,
        ColorChannel.underpantsTrim: 0xFFF6DCD8,
      }),
      Colorway('Emerald and yellow', {
        ColorChannel.underpants: 0xFF168060,
        ColorChannel.underpantsTrim: 0xFFF4DC4A,
      }),
      Colorway('Peri and orange', {
        ColorChannel.underpants: 0xFF7E88DC,
        ColorChannel.underpantsTrim: 0xFFF6883A,
      }),
    ],
  ),
  LowPart(
    id: 'low_under_seamless',
    slot: PartSlot.underpants,
    label: 'Seamless hipsters',
    cut: LowBottomCut.skin,
    paint: LowBottomPaint.under(
      const LowUnder(high: 0.03, side: -0.09, front: 1.15, back: 1.56),
    ),
    own: const {ColorChannel.underpants: 0xFFA987AC},
    colorways: const [
      Colorway('Charcoal', {ColorChannel.underpants: 0xFF34353B}),
      Colorway('Clay', {ColorChannel.underpants: 0xFFB8664A}),
      Colorway('Pistachio', {ColorChannel.underpants: 0xFFB4D08C}),
      Colorway('Cornflower', {ColorChannel.underpants: 0xFF6C92DC}),
    ],
  ),
  // ------------------------------------------------------------ bras
  LowPart(
    id: 'low_bra_seamless',
    slot: PartSlot.bra,
    label: 'Seamless bralette',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(const LowBra(LowCup.scoop, wire: false)),
    own: const {ColorChannel.bra: 0xFF34353B},
    colorways: const [
      Colorway('Cloud', {ColorChannel.bra: 0xFFEEF0F2}),
      Colorway('Clay', {ColorChannel.bra: 0xFFB8664A}),
      Colorway('Pistachio', {ColorChannel.bra: 0xFFB4D08C}),
      Colorway('Blush', {ColorChannel.bra: 0xFFF0CDD4}),
    ],
  ),
  LowPart(
    id: 'low_bra_tshirt',
    slot: PartSlot.bra,
    label: 'T-shirt bra',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(const LowBra(LowCup.tshirt, strap: 0.009)),
    own: const {ColorChannel.bra: 0xFFF2F2F0},
    colorways: const [
      Colorway('Beige', {ColorChannel.bra: 0xFFE2C6B4}),
      Colorway('Dove', {ColorChannel.bra: 0xFFB9BCC4}),
      Colorway('Black', {ColorChannel.bra: 0xFF2A2A30}),
      Colorway('Blush', {ColorChannel.bra: 0xFFF0CDD4}),
    ],
  ),
  LowPart(
    id: 'low_bra_smooth',
    slot: PartSlot.bra,
    label: 'Smooth underwired bra',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(const LowBra(LowCup.plunge)),
    own: const {ColorChannel.bra: 0xFF26262C},
    colorways: const [
      Colorway('Honey', {ColorChannel.bra: 0xFFC99A74}),
      Colorway('Emerald', {ColorChannel.bra: 0xFF168060}),
      Colorway('Coral', {ColorChannel.bra: 0xFFF0705C}),
      Colorway('Periwinkle', {ColorChannel.bra: 0xFF7E88DC}),
    ],
  ),
  LowPart(
    id: 'low_bra_full_cup',
    slot: PartSlot.bra,
    label: 'Full-cup bra',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(const LowBra(LowCup.full, strap: 0.02)),
    own: const {ColorChannel.bra: 0xFFD8B096},
    colorways: const [
      Colorway('Cocoa', {ColorChannel.bra: 0xFF6E452E}),
      Colorway('Marigold', {ColorChannel.bra: 0xFFF2AE2E}),
      Colorway('Midnight', {ColorChannel.bra: 0xFF272E56}),
      Colorway('Sage', {ColorChannel.bra: 0xFF9DBB9A}),
    ],
  ),
  LowPart(
    id: 'low_bra_lace_full',
    slot: PartSlot.bra,
    label: 'Full-cup lace bra',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(
      const LowBra(
        LowCup.full,
        stuff: LowStuff.lace,
        edge: LowEdge.lace,
        strap: 0.018,
        bow: true,
      ),
    ),
    own: const {ColorChannel.bra: 0xFFF0F0F0, ColorChannel.braTrim: 0xFFF8F8F8},
    names: const {ColorChannel.braTrim: 'Edges'},
    colorways: const [
      Colorway('Fuchsia and navy', {
        ColorChannel.bra: 0xFFD83A8C,
        ColorChannel.braTrim: 0xFF1E2454,
      }),
      Colorway('Forest and mint', {
        ColorChannel.bra: 0xFF1E5A40,
        ColorChannel.braTrim: 0xFFA8E8C8,
      }),
      Colorway('Scarlet and gold', {
        ColorChannel.bra: 0xFFB81428,
        ColorChannel.braTrim: 0xFFE4B848,
      }),
    ],
  ),
  LowPart(
    id: 'low_bra_lace_balcony',
    slot: PartSlot.bra,
    label: 'Lace balconette',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(
      const LowBra(
        LowCup.demi,
        stuff: LowStuff.lace,
        edge: LowEdge.lace,
        bow: true,
      ),
    ),
    own: const {ColorChannel.bra: 0xFF5A3466, ColorChannel.braTrim: 0xFF6E4480},
    names: const {ColorChannel.braTrim: 'Edges'},
    colorways: const [
      Colorway('Emerald and gold', {
        ColorChannel.bra: 0xFF14785A,
        ColorChannel.braTrim: 0xFFE4B848,
      }),
      Colorway('Peach and plum', {
        ColorChannel.bra: 0xFFF4B090,
        ColorChannel.braTrim: 0xFF7A2A58,
      }),
      Colorway('Royal and sky', {
        ColorChannel.bra: 0xFF3044A4,
        ColorChannel.braTrim: 0xFF8CC8F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_bra_triangle',
    slot: PartSlot.bra,
    label: 'Soft triangle bra',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(
      const LowBra(
        LowCup.triangle,
        edge: LowEdge.bound,
        strap: 0.011,
        wire: false,
        bow: true,
      ),
    ),
    own: const {ColorChannel.bra: 0xFFF2C4D0, ColorChannel.braTrim: 0xFFF8DCE2},
    names: const {ColorChannel.braTrim: 'Edges'},
    colorways: const [
      Colorway('Mint and rust', {
        ColorChannel.bra: 0xFFA8E0C4,
        ColorChannel.braTrim: 0xFFC0573A,
      }),
      Colorway('Aqua and lemon', {
        ColorChannel.bra: 0xFF4EC4C8,
        ColorChannel.braTrim: 0xFFF6EE8C,
      }),
      Colorway('Ink and orange', {
        ColorChannel.bra: 0xFF28304E,
        ColorChannel.braTrim: 0xFFF6883A,
      }),
    ],
  ),
  LowPart(
    id: 'low_bra_plunge_band',
    slot: PartSlot.bra,
    label: 'Plunge bra, wide straps',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(
      const LowBra(LowCup.plunge, strap: 0.02, band: 0.016),
    ),
    own: const {ColorChannel.bra: 0xFFF0B4C0, ColorChannel.braTrim: 0xFFD8D8DC},
    names: const {ColorChannel.braTrim: 'Band and straps'},
    colorways: const [
      Colorway('Violet and lime', {
        ColorChannel.bra: 0xFF6A48B4,
        ColorChannel.braTrim: 0xFFC6E84A,
      }),
      Colorway('Teal and coral', {
        ColorChannel.bra: 0xFF168A8C,
        ColorChannel.braTrim: 0xFFF4705E,
      }),
      Colorway('Red and black', {
        ColorChannel.bra: 0xFFB01E30,
        ColorChannel.braTrim: 0xFF1E1C22,
      }),
    ],
  ),
  LowPart(
    id: 'low_bra_marl',
    slot: PartSlot.bra,
    label: 'Marl bra, striped band',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(
      const LowBra(
        LowCup.plunge,
        stuff: LowStuff.marl,
        strap: 0.018,
        band: 0.018,
      ),
    ),
    own: const {ColorChannel.bra: 0xFFA9ABB0, ColorChannel.braTrim: 0xFFF2F2F2},
    names: const {ColorChannel.braTrim: 'Band and straps'},
    colorways: const [
      Colorway('Moss and mustard', {
        ColorChannel.bra: 0xFF74865A,
        ColorChannel.braTrim: 0xFFE8B93A,
      }),
      Colorway('Denim and white', {
        ColorChannel.bra: 0xFF5E7CA8,
        ColorChannel.braTrim: 0xFFF2F2F2,
      }),
      Colorway('Rose and wine', {
        ColorChannel.bra: 0xFFD88A9A,
        ColorChannel.braTrim: 0xFF7A1C38,
      }),
    ],
  ),
  LowPart(
    id: 'low_bra_demi',
    slot: PartSlot.bra,
    label: 'Smooth demi bra',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(const LowBra(LowCup.demi, strap: 0.013)),
    own: const {ColorChannel.bra: 0xFFB08CB6},
    colorways: const [
      Colorway('Dusty pink', {ColorChannel.bra: 0xFFDCA6A8}),
      Colorway('Turquoise', {ColorChannel.bra: 0xFF28B4B4}),
      Colorway('Rust', {ColorChannel.bra: 0xFFB0522C}),
      Colorway('Black', {ColorChannel.bra: 0xFF26262C}),
    ],
  ),
  LowPart(
    id: 'low_bra_lace_edge',
    slot: PartSlot.bra,
    label: 'Demi bra, lace edge',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(
      const LowBra(LowCup.demi, edge: LowEdge.lace, bow: true),
    ),
    own: const {ColorChannel.bra: 0xFF26262C, ColorChannel.braTrim: 0xFF3A3A44},
    names: const {ColorChannel.braTrim: 'Lace'},
    colorways: const [
      Colorway('Sky and lemon', {
        ColorChannel.bra: 0xFF8CC4EA,
        ColorChannel.braTrim: 0xFFF6EE8C,
      }),
      Colorway('Honey and brown', {
        ColorChannel.bra: 0xFFEEB450,
        ColorChannel.braTrim: 0xFF6E3E22,
      }),
      Colorway('Pearl and lavender', {
        ColorChannel.bra: 0xFFECE8E2,
        ColorChannel.braTrim: 0xFFA48CDC,
      }),
    ],
  ),
  LowPart(
    id: 'low_bra_ribbed',
    slot: PartSlot.bra,
    label: 'Ribbed bralette',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(
      const LowBra(
        LowCup.scoop,
        stuff: LowStuff.ribbed,
        edge: LowEdge.bound,
        strap: 0.012,
        wire: false,
      ),
    ),
    own: const {ColorChannel.bra: 0xFFC79A74, ColorChannel.braTrim: 0xFFBD8F69},
    names: const {ColorChannel.braTrim: 'Edges'},
    colorways: const [
      Colorway('Olive and apricot', {
        ColorChannel.bra: 0xFF7A8440,
        ColorChannel.braTrim: 0xFFF4B27A,
      }),
      Colorway('Cobalt and ice', {
        ColorChannel.bra: 0xFF2F52B8,
        ColorChannel.braTrim: 0xFFBCD8F4,
      }),
      Colorway('Raspberry and sand', {
        ColorChannel.bra: 0xFFB82A5C,
        ColorChannel.braTrim: 0xFFEED6B0,
      }),
    ],
  ),
  LowPart(
    id: 'low_bra_sports',
    slot: PartSlot.bra,
    label: 'Racerback sports bra',
    cut: LowTopCut.bare,
    paint: LowTopPaint.bare(
      const LowBra(LowCup.racer, strap: 0.034, band: 0.024, wire: false),
    ),
    own: const {ColorChannel.bra: 0xFFB01E30, ColorChannel.braTrim: 0xFF1E1C22},
    names: const {ColorChannel.braTrim: 'Band'},
    colorways: const [
      Colorway('Lime and grape', {
        ColorChannel.bra: 0xFFB8E04A,
        ColorChannel.braTrim: 0xFF5A3292,
      }),
      Colorway('Sky and orange', {
        ColorChannel.bra: 0xFF5AB0E8,
        ColorChannel.braTrim: 0xFFF6822A,
      }),
      Colorway('Charcoal and pink', {
        ColorChannel.bra: 0xFF3A3B42,
        ColorChannel.braTrim: 0xFFF46CA8,
      }),
    ],
  ),
];
