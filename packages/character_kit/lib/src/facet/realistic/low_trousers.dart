// The low-poly figures' trousers and shorts, from the owner's photos:
// each a cut (`ps2_trousers.dart`), what is sewn on it
// (`ps2_trouser_paint.dart`) and its colours.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

final lowTrousers = <LowPart>[
  LowPart(
    id: 'low_shorts_floral',
    slot: PartSlot.bottom,
    label: 'Loose floral shorts',
    cut: LowBottomCut(LowLegCuts.looseShorts, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.floral,
        waist: LowWaist.elastic,
        folds: 0.9,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFF2D23A,
      ColorChannel.bottomTrim: 0xFFE83A6A,
      ColorChannel.bottomMetal: 0xFF1F8A5A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Flowers',
      ColorChannel.bottomMetal: 'Leaves',
    },
    colorways: const [
      Colorway('Midnight garden', {
        ColorChannel.bottom: 0xFF22264E,
        ColorChannel.bottomTrim: 0xFFFF7A5A,
        ColorChannel.bottomMetal: 0xFF3AC0A0,
      }),
      Colorway('Pink lagoon', {
        ColorChannel.bottom: 0xFFF48AB0,
        ColorChannel.bottomTrim: 0xFFFFF0A0,
        ColorChannel.bottomMetal: 0xFF1A5A8A,
      }),
      Colorway('Tangerine grove', {
        ColorChannel.bottom: 0xFFF07A2A,
        ColorChannel.bottomTrim: 0xFFFFF4E0,
        ColorChannel.bottomMetal: 0xFF2A6A3A,
      }),
      Colorway('Parchment', {
        ColorChannel.bottom: 0xFFEADFC4,
        ColorChannel.bottomTrim: 0xFFB06A5A,
        ColorChannel.bottomMetal: 0xFF7A7A4A,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_knit',
    slot: PartSlot.bottom,
    label: 'High knit shorts, zigzags',
    cut: LowBottomCut(LowLegCuts.hotShorts, loose: false, rise: 0.09),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.knit,
        waist: LowWaist.elastic,
        folds: 0.15,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF3A2A8A,
      ColorChannel.bottomTrim: 0xFFFF8A3A,
      ColorChannel.bottomMetal: 0xFF5AE0C8,
    },
    names: const {
      ColorChannel.bottomTrim: 'First zigzag',
      ColorChannel.bottomMetal: 'Second zigzag',
    },
    colorways: const [
      Colorway('Fruit salad', {
        ColorChannel.bottom: 0xFFF0486A,
        ColorChannel.bottomTrim: 0xFFFFE05A,
        ColorChannel.bottomMetal: 0xFF6AD06A,
      }),
      Colorway('Seaside', {
        ColorChannel.bottom: 0xFFF4F0DC,
        ColorChannel.bottomTrim: 0xFF1F7AC0,
        ColorChannel.bottomMetal: 0xFFF0503A,
      }),
      Colorway('Moss and lilac', {
        ColorChannel.bottom: 0xFF5A7030,
        ColorChannel.bottomTrim: 0xFFC8A0F0,
        ColorChannel.bottomMetal: 0xFFF4E4B0,
      }),
      Colorway('Chestnut', {
        ColorChannel.bottom: 0xFF6A3428,
        ColorChannel.bottomTrim: 0xFFC88A5A,
        ColorChannel.bottomMetal: 0xFFE8D0B0,
      }),
    ],
  ),
  LowPart(
    id: 'low_dungarees',
    slot: PartSlot.bottom,
    label: 'Denim dungarees',
    cut: LowBottomCut(LowLegCuts.loose, rise: 0.05, bib: true),
    paint: LowBottomPaint(
      const LowTrousers(
        waist: LowWaist.bib,
        stitch: true,
        fade: 0.8,
        folds: 0.8,
        stack: 0.5,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF5F8CC4,
      ColorChannel.bottomTrim: 0xFFE4E8EE,
      ColorChannel.bottomMetal: 0xFFC2C4CA,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Buckles and buttons',
    },
    colorways: const [
      Colorway('Grape soda', {
        ColorChannel.bottom: 0xFF7A54B8,
        ColorChannel.bottomTrim: 0xFFFFD25A,
        ColorChannel.bottomMetal: 0xFFE8B84A,
      }),
      Colorway('Tomato', {
        ColorChannel.bottom: 0xFFD8482E,
        ColorChannel.bottomTrim: 0xFFFFE2B0,
        ColorChannel.bottomMetal: 0xFFD8DCE2,
      }),
      Colorway('Sea green', {
        ColorChannel.bottom: 0xFF2C9A88,
        ColorChannel.bottomTrim: 0xFFFFB38A,
        ColorChannel.bottomMetal: 0xFFE8B84A,
      }),
      Colorway('Night with neon', {
        ColorChannel.bottom: 0xFF2C3058,
        ColorChannel.bottomTrim: 0xFFC4F03C,
        ColorChannel.bottomMetal: 0xFFB8BCC8,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_worn',
    slot: PartSlot.bottom,
    label: 'Worn light jeans',
    cut: LowBottomCut(LowLegCuts.straight, rise: 0.02),
    paint: LowBottomPaint(const LowTrousers(fade: 1, stitch: true), fine: true),
    own: const {
      ColorChannel.bottom: 0xFF9DB9D6,
      ColorChannel.bottomTrim: 0xFFD9C4A0,
      ColorChannel.bottomMetal: 0xFFB87848,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Butter', {ColorChannel.bottom: 0xFFE8D08A}),
      Colorway('Lilac haze', {ColorChannel.bottom: 0xFFB8A4D8}),
      Colorway('Mint', {ColorChannel.bottom: 0xFF9AD0B4}),
    ],
  ),
  LowPart(
    id: 'low_jeans_black',
    slot: PartSlot.bottom,
    label: 'Slim black jeans',
    cut: LowBottomCut(LowLegCuts.skinny, loose: false, rise: 0.01),
    paint: LowBottomPaint(
      const LowTrousers(fade: 0.1, stitch: true),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF2A2A2E,
      ColorChannel.bottomTrim: 0xFF5A5A62,
      ColorChannel.bottomMetal: 0xFFA8A8AE,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Oxblood', {ColorChannel.bottom: 0xFF5A1E28}),
      Colorway('Bottle green', {ColorChannel.bottom: 0xFF1F4A3C}),
      Colorway('Tangerine', {ColorChannel.bottom: 0xFFD8662A}),
    ],
  ),
  LowPart(
    id: 'low_cargos_twill',
    slot: PartSlot.bottom,
    label: 'Heavy twill cargos',
    cut: LowBottomCut(LowLegCuts.loose, rise: 0.02),
    paint: LowBottomPaint(
      const LowTrousers(cloth: LowCloth.twill, stitch: true),
    ),
    own: const {
      ColorChannel.bottom: 0xFF8A8457,
      ColorChannel.bottomTrim: 0xFF5E5A3C,
      ColorChannel.bottomMetal: 0xFF8E8E8A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Clay', {ColorChannel.bottom: 0xFFB0603E}),
      Colorway('Storm blue', {ColorChannel.bottom: 0xFF48607C}),
      Colorway('Plum', {ColorChannel.bottom: 0xFF5E3A5C}),
    ],
  ),
  LowPart(
    id: 'low_track_striped',
    slot: PartSlot.bottom,
    label: 'Track trousers, white stripes',
    cut: LowBottomCut(LowLegCuts.gathered, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(cloth: LowCloth.jersey, sewn: {LowSewn.sides}),
    ),
    own: const {
      ColorChannel.bottom: 0xFF1F6F8B,
      ColorChannel.bottomTrim: 0xFFF4F4F2,
      ColorChannel.bottomMetal: 0xFFC8C8CC,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Tomato', {ColorChannel.bottom: 0xFFC8382E}),
      Colorway('Violet', {ColorChannel.bottom: 0xFF5A3FA0}),
      Colorway('Moss', {ColorChannel.bottom: 0xFF4F6B2E}),
    ],
  ),
  LowPart(
    id: 'low_trousers_leather',
    slot: PartSlot.bottom,
    label: 'Leather trousers',
    cut: LowBottomCut(LowLegCuts.boot, loose: false, rise: 0.02),
    paint: LowBottomPaint(const LowTrousers(stitch: true)),
    own: const {
      ColorChannel.bottom: 0xFF3A2A26,
      ColorChannel.bottomTrim: 0xFF1E1614,
      ColorChannel.bottomMetal: 0xFFB8B8BC,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Black', {ColorChannel.bottom: 0xFF26262A}),
      Colorway('Cherry', {ColorChannel.bottom: 0xFF7A1E26}),
      Colorway('Teal', {ColorChannel.bottom: 0xFF1F5C60}),
    ],
  ),
  LowPart(
    id: 'low_jeans_balloon',
    slot: PartSlot.bottom,
    label: 'Drawstring balloon jeans',
    cut: LowBottomCut(LowLegCuts.balloon, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        waist: LowWaist.drawstring,
        sewn: {LowSewn.tiePocket, LowSewn.curve, LowSewn.ruche},
        fade: 0.7,
        folds: 1,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF5E84AD,
      ColorChannel.bottomMetal: 0xFFF1E8C8,
    },
    names: const {ColorChannel.bottomMetal: 'Drawstring'},
    colorways: const [
      Colorway('Peach and plum', {
        ColorChannel.bottom: 0xFFF2A07A,
        ColorChannel.bottomMetal: 0xFF5B1F4E,
      }),
      Colorway('Seafoam', {
        ColorChannel.bottom: 0xFF74C2A8,
        ColorChannel.bottomMetal: 0xFFF6F1DE,
      }),
      Colorway('Night sky', {
        ColorChannel.bottom: 0xFF2C3566,
        ColorChannel.bottomMetal: 0xFFF2C230,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_panelled',
    slot: PartSlot.bottom,
    label: 'Panelled jeans, elastic hems',
    cut: LowBottomCut(LowLegCuts.gathered, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.panels, LowSewn.hemStripe},
        fade: 0.9,
        folds: 0.6,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF7394B8,
      ColorChannel.bottomTrim: 0xFF4A3FA8,
      ColorChannel.bottomMetal: 0xFFC9B98A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Hem stripes',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Mint and tangerine', {
        ColorChannel.bottom: 0xFF8CCBB0,
        ColorChannel.bottomTrim: 0xFFF0701E,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Violet and lime', {
        ColorChannel.bottom: 0xFF7D63B8,
        ColorChannel.bottomTrim: 0xFF9BD12E,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Charcoal and hot pink', {
        ColorChannel.bottom: 0xFF4A4C55,
        ColorChannel.bottomTrim: 0xFFF03A8C,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_deep_cuff',
    slot: PartSlot.bottom,
    label: 'Light jeans, deep cuffs',
    cut: LowBottomCut(LowLegCuts.deepCuff, rise: 0.02),
    paint: LowBottomPaint(
      const LowTrousers(sewn: {LowSewn.smallRips}, fade: 1, folds: 0.4),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF8FB4D2,
      ColorChannel.bottomTrim: 0xFFD3DEE6,
      ColorChannel.bottomMetal: 0xFFB9A27C,
    },
    names: const {
      ColorChannel.bottomTrim: 'Cuffs',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Raw indigo and khaki', {
        ColorChannel.bottom: 0xFF2B3B5C,
        ColorChannel.bottomTrim: 0xFF8D8A5E,
        ColorChannel.bottomMetal: 0xFFB9A27C,
      }),
      Colorway('Butter and sky', {
        ColorChannel.bottom: 0xFFF0D98A,
        ColorChannel.bottomTrim: 0xFF9CCBE8,
        ColorChannel.bottomMetal: 0xFF8A6A3A,
      }),
      Colorway('Rose and cream', {
        ColorChannel.bottom: 0xFFD9788C,
        ColorChannel.bottomTrim: 0xFFF6E9D2,
        ColorChannel.bottomMetal: 0xFFE0C080,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_foldover',
    slot: PartSlot.bottom,
    label: 'Fold-over waist jeans',
    cut: LowBottomCut(LowLegCuts.taperedCrop, rise: 0.045),
    paint: LowBottomPaint(
      const LowTrousers(
        waist: LowWaist.foldover,
        sewn: {LowSewn.patches, LowSewn.pleats},
        fade: 1,
        folds: 0.6,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF9DB6CB,
      ColorChannel.bottomTrim: 0xFFE0617F,
      ColorChannel.bottomMetal: 0xFF6E5A45,
    },
    names: const {
      ColorChannel.bottomTrim: 'Waist lining',
      ColorChannel.bottomMetal: 'Buttons',
    },
    colorways: const [
      Colorway('Aqua and orange', {
        ColorChannel.bottom: 0xFF6FC0C4,
        ColorChannel.bottomTrim: 0xFFF2822E,
        ColorChannel.bottomMetal: 0xFF5A4030,
      }),
      Colorway('Lilac and green', {
        ColorChannel.bottom: 0xFFB4A2DC,
        ColorChannel.bottomTrim: 0xFF2FA05A,
        ColorChannel.bottomMetal: 0xFFE8C35A,
      }),
      Colorway('Black and turquoise', {
        ColorChannel.bottom: 0xFF3A3B42,
        ColorChannel.bottomTrim: 0xFF22B8B4,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_seventies',
    slot: PartSlot.bottom,
    label: 'High-waisted wide flares',
    cut: LowBottomCut(LowLegCuts.bigFlare, loose: false, rise: 0.055),
    paint: LowBottomPaint(const LowTrousers(fade: 0.9, folds: 0.5), fine: true),
    own: const {
      ColorChannel.bottom: 0xFF6D95C6,
      ColorChannel.bottomMetal: 0xFFC9A25A,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('Mustard', {
        ColorChannel.bottom: 0xFFD9A02A,
        ColorChannel.bottomMetal: 0xFF6A3A1E,
      }),
      Colorway('Burgundy', {
        ColorChannel.bottom: 0xFF7E2238,
        ColorChannel.bottomMetal: 0xFFE0B85A,
      }),
      Colorway('Avocado', {
        ColorChannel.bottom: 0xFF7C8F3A,
        ColorChannel.bottomMetal: 0xFFE0B85A,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_diamond',
    slot: PartSlot.bottom,
    label: 'Low flares, pointed knee seams',
    cut: LowBottomCut(LowLegCuts.flare, loose: false),
    paint: LowBottomPaint(
      const LowTrousers(sewn: {LowSewn.kneeSeam}, fade: 1, folds: 0.4),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF92B2D6,
      ColorChannel.bottomMetal: 0xFFC9CBD0,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('Ice pink', {
        ColorChannel.bottom: 0xFFF0B6C6,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Petrol', {
        ColorChannel.bottom: 0xFF1F5F70,
        ColorChannel.bottomMetal: 0xFFE8B050,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_pinroll',
    slot: PartSlot.bottom,
    label: 'High tapered jeans, pinrolled',
    cut: LowBottomCut(LowLegCuts.pinroll, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        waist: LowWaist.fly,
        sewn: {LowSewn.yokeFront},
        fade: 0.9,
        folds: 0.4,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF5F87B8,
      ColorChannel.bottomTrim: 0xFFA9C0D8,
      ColorChannel.bottomMetal: 0xFFB7A070,
    },
    names: const {
      ColorChannel.bottomTrim: 'Pinroll',
      ColorChannel.bottomMetal: 'Buttons',
    },
    colorways: const [
      Colorway('Raspberry', {
        ColorChannel.bottom: 0xFFC2305E,
        ColorChannel.bottomTrim: 0xFFF0A0B8,
        ColorChannel.bottomMetal: 0xFFE8D080,
      }),
      Colorway('Emerald', {
        ColorChannel.bottom: 0xFF1F8A5C,
        ColorChannel.bottomTrim: 0xFFA6DCC0,
        ColorChannel.bottomMetal: 0xFFE8D080,
      }),
      Colorway('Bleached stone', {
        ColorChannel.bottom: 0xFFD8D0C0,
        ColorChannel.bottomTrim: 0xFFF4EFE4,
        ColorChannel.bottomMetal: 0xFF7A6A50,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_cargo_flare',
    slot: PartSlot.bottom,
    label: 'Dirty-wash cargo flares',
    cut: LowBottomCut(LowLegCuts.bigFlare, loose: false),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.cargoStraps, LowSewn.whiskers},
        fade: 1,
        folds: 0.5,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF46607C,
      ColorChannel.bottomMetal: 0xFFB9A070,
    },
    names: const {ColorChannel.bottomMetal: 'Studs'},
    colorways: const [
      Colorway('Rusted', {
        ColorChannel.bottom: 0xFF8A5636,
        ColorChannel.bottomMetal: 0xFFE8D8B0,
      }),
      Colorway('Moss', {
        ColorChannel.bottom: 0xFF55683A,
        ColorChannel.bottomMetal: 0xFFD8D0A0,
      }),
      Colorway('Plum', {
        ColorChannel.bottom: 0xFF5E3A62,
        ColorChannel.bottomMetal: 0xFFE0E0E6,
      }),
    ],
  ),
  LowPart(
    id: 'low_flares_check',
    slot: PartSlot.bottom,
    label: 'Checked flares',
    cut: LowBottomCut(LowLegCuts.flare, loose: false, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.check,
        waist: LowWaist.elastic,
        folds: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFF0DFBE,
      ColorChannel.bottomTrim: 0xFF2C3040,
      ColorChannel.bottomMetal: 0xFFA8482C,
    },
    names: const {
      ColorChannel.bottomTrim: 'Dark check',
      ColorChannel.bottomMetal: 'Bright check',
    },
    colorways: const [
      Colorway('Lime and violet', {
        ColorChannel.bottom: 0xFFE6F0B8,
        ColorChannel.bottomTrim: 0xFF4A2A86,
        ColorChannel.bottomMetal: 0xFF7DB81E,
      }),
      Colorway('Pink and cocoa', {
        ColorChannel.bottom: 0xFFF9D3DC,
        ColorChannel.bottomTrim: 0xFF5A2E22,
        ColorChannel.bottomMetal: 0xFFE8487E,
      }),
      Colorway('Teal and tangerine', {
        ColorChannel.bottom: 0xFFDDF0EC,
        ColorChannel.bottomTrim: 0xFF0F5E66,
        ColorChannel.bottomMetal: 0xFFF5822A,
      }),
    ],
  ),
  LowPart(
    id: 'low_capri_track',
    slot: PartSlot.bottom,
    label: 'Track capris, side stripes',
    cut: LowBottomCut(LowLegCuts.capri, loose: false),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.drawstring,
        sewn: {LowSewn.stripes},
        folds: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF4A2C22,
      ColorChannel.bottomTrim: 0xFF4FC6CF,
      ColorChannel.bottomMetal: 0xFF4FC6CF,
    },
    names: const {
      ColorChannel.bottomTrim: 'Waist and stripes',
      ColorChannel.bottomMetal: 'Drawstring',
    },
    colorways: const [
      Colorway('Navy and lemon', {
        ColorChannel.bottom: 0xFF232C58,
        ColorChannel.bottomTrim: 0xFFF2E05A,
        ColorChannel.bottomMetal: 0xFFF2E05A,
      }),
      Colorway('Berry and pink', {
        ColorChannel.bottom: 0xFF7A1F4A,
        ColorChannel.bottomTrim: 0xFFFFA6C8,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Olive and orange', {
        ColorChannel.bottom: 0xFF5A6232,
        ColorChannel.bottomTrim: 0xFFF58A2C,
        ColorChannel.bottomMetal: 0xFFF6EED8,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_bootcut',
    slot: PartSlot.bottom,
    label: 'Faded dark bootcut',
    cut: LowBottomCut(LowLegCuts.boot, loose: false, rise: 0.026),
    paint: LowBottomPaint(const LowTrousers(crisp: true), fine: true),
    own: const {
      ColorChannel.bottom: 0xFF2F4262,
      ColorChannel.bottomTrim: 0xFFD6AE72,
      ColorChannel.bottomMetal: 0xFFC09858,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Tobacco', {
        ColorChannel.bottom: 0xFF7A5230,
        ColorChannel.bottomTrim: 0xFFF0C878,
        ColorChannel.bottomMetal: 0xFFD8B060,
      }),
      Colorway('Forest', {
        ColorChannel.bottom: 0xFF2F5A46,
        ColorChannel.bottomTrim: 0xFFE8D8A0,
        ColorChannel.bottomMetal: 0xFFD8B060,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_two_tone',
    slot: PartSlot.bottom,
    label: 'Two-tone straight jeans',
    cut: LowBottomCut(LowLegCuts.straight),
    paint: LowBottomPaint(
      const LowTrousers(sewn: {LowSewn.sides}, fade: 0.25, folds: 0.4),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF5B3220,
      ColorChannel.bottomTrim: 0xFF1E2536,
      ColorChannel.bottomMetal: 0xFFC09050,
    },
    names: const {
      ColorChannel.bottomTrim: 'Sides and pockets',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Cobalt and coral', {
        ColorChannel.bottom: 0xFF2A50B8,
        ColorChannel.bottomTrim: 0xFFF4735A,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Sand and forest', {
        ColorChannel.bottom: 0xFFD6BE92,
        ColorChannel.bottomTrim: 0xFF1F4A3A,
        ColorChannel.bottomMetal: 0xFF8A5A30,
      }),
      Colorway('Lilac and grape', {
        ColorChannel.bottom: 0xFFB9A3E0,
        ColorChannel.bottomTrim: 0xFF43246E,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_star',
    slot: PartSlot.bottom,
    label: 'Star pocket wide jeans',
    cut: LowBottomCut(LowLegCuts.wide),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.starPocket, LowSewn.hemPanels},
        fade: 0.5,
        folds: 0.6,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF2F5BC0,
      ColorChannel.bottomMetal: 0xFFD0D2D8,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('Tomato', {
        ColorChannel.bottom: 0xFFD0402C,
        ColorChannel.bottomMetal: 0xFFF0E0B0,
      }),
      Colorway('Grass', {
        ColorChannel.bottom: 0xFF3C9A3C,
        ColorChannel.bottomMetal: 0xFFF0E0B0,
      }),
      Colorway('Black', {
        ColorChannel.bottom: 0xFF34353C,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_ripped_wide',
    slot: PartSlot.bottom,
    label: 'Ripped wide jeans',
    cut: LowBottomCut(LowLegCuts.wide, rise: 0.02),
    paint: LowBottomPaint(
      const LowTrousers(sewn: {LowSewn.rips}, fade: 1.1, folds: 0.5),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF93B3D2,
      ColorChannel.bottomMetal: 0xFFC0A878,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('White', {
        ColorChannel.bottom: 0xFFDADDE2,
        ColorChannel.bottomMetal: 0xFF9A9CA4,
      }),
      Colorway('Blush', {
        ColorChannel.bottom: 0xFFE8A6AE,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Smoke', {
        ColorChannel.bottom: 0xFF6A6C76,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_bleached',
    slot: PartSlot.bottom,
    label: 'Bleached, ripped and rolled',
    cut: LowBottomCut(LowLegCuts.pinroll, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.bleach, LowSewn.rips},
        fade: 1.1,
        folds: 0.4,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF4F86C0,
      ColorChannel.bottomTrim: 0xFFC6D8E8,
      ColorChannel.bottomMetal: 0xFFB7A070,
    },
    names: const {
      ColorChannel.bottomTrim: 'Cuffs',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Magenta', {
        ColorChannel.bottom: 0xFFC02C86,
        ColorChannel.bottomTrim: 0xFFF4C6E0,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Orange soda', {
        ColorChannel.bottom: 0xFFE8641E,
        ColorChannel.bottomTrim: 0xFFFBDDC0,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Black', {
        ColorChannel.bottom: 0xFF2E2E36,
        ColorChannel.bottomTrim: 0xFFB8AFA0,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_studded',
    slot: PartSlot.bottom,
    label: 'Studded frayed shorts',
    cut: LowBottomCut(LowLegCuts.kneeShorts, loose: false, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.bands, LowSewn.studs, LowSewn.frayed},
        fade: 0.8,
        folds: 0.3,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF4A6488,
      ColorChannel.bottomMetal: 0xFFC09A58,
    },
    names: const {ColorChannel.bottomMetal: 'Studs'},
    colorways: const [
      Colorway('Washed black', {
        ColorChannel.bottom: 0xFF3C3D45,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
      Colorway('Violet', {
        ColorChannel.bottom: 0xFF6A4CA8,
        ColorChannel.bottomMetal: 0xFFE8D060,
      }),
    ],
  ),
  LowPart(
    id: 'low_cargos_tied',
    slot: PartSlot.bottom,
    label: 'Loose cargos, tied hems',
    cut: LowBottomCut(LowLegCuts.tied, rise: 0.02),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        waist: LowWaist.belted,
        sewn: {LowSewn.slantCargo, LowSewn.pleats},
        folds: 0.9,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF5C5A42,
      ColorChannel.bottomMetal: 0xFFC8C9CC,
    },
    names: const {ColorChannel.bottomMetal: 'Buckle'},
    colorways: const [
      Colorway('Terracotta', {
        ColorChannel.bottom: 0xFFB4583A,
        ColorChannel.bottomMetal: 0xFFE8D8B0,
      }),
      Colorway('Dusty blue', {
        ColorChannel.bottom: 0xFF6C86A6,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Mauve', {
        ColorChannel.bottom: 0xFF8F6A86,
        ColorChannel.bottomMetal: 0xFFE8D8B0,
      }),
    ],
  ),
  LowPart(
    id: 'low_flares_studded',
    slot: PartSlot.bottom,
    label: 'Low flares, studded pockets',
    cut: LowBottomCut(LowLegCuts.flare, loose: false),
    paint: LowBottomPaint(
      const LowTrousers(sewn: {LowSewn.studs}, fade: 0.2, folds: 0.4),
    ),
    own: const {
      ColorChannel.bottom: 0xFF26262B,
      ColorChannel.bottomMetal: 0xFFD4D6DC,
    },
    names: const {ColorChannel.bottomMetal: 'Studs'},
    colorways: const [
      Colorway('Oxblood', {
        ColorChannel.bottom: 0xFF5A1A24,
        ColorChannel.bottomMetal: 0xFFE8C870,
      }),
      Colorway('Bottle green', {
        ColorChannel.bottom: 0xFF17463A,
        ColorChannel.bottomMetal: 0xFFD4D6DC,
      }),
    ],
  ),
  LowPart(
    id: 'low_leggings_print',
    slot: PartSlot.bottom,
    label: 'Printed leggings',
    cut: LowBottomCut(LowLegCuts.leggings, loose: false, rise: 0.055),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.print,
        waist: LowWaist.elastic,
        folds: 0.15,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF17171C,
      ColorChannel.bottomTrim: 0xFFE83A94,
      ColorChannel.bottomMetal: 0xFF2FA8DC,
    },
    names: const {
      ColorChannel.bottomTrim: 'First shapes',
      ColorChannel.bottomMetal: 'Second shapes',
    },
    colorways: const [
      Colorway('Violet arcade', {
        ColorChannel.bottom: 0xFF3A1F78,
        ColorChannel.bottomTrim: 0xFF8FE03A,
        ColorChannel.bottomMetal: 0xFFFF8A2C,
      }),
      Colorway('Mint', {
        ColorChannel.bottom: 0xFFBCEBD6,
        ColorChannel.bottomTrim: 0xFFE8486A,
        ColorChannel.bottomMetal: 0xFF3A56C8,
      }),
      Colorway('Lemon', {
        ColorChannel.bottom: 0xFFF6E45A,
        ColorChannel.bottomTrim: 0xFF1F9A8C,
        ColorChannel.bottomMetal: 0xFFE8486A,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_puddle',
    slot: PartSlot.bottom,
    label: 'Puddling skate jeans',
    cut: LowBottomCut(LowLegCuts.puddle),
    paint: LowBottomPaint(
      const LowTrousers(sewn: {LowSewn.thighs}, fade: 1, folds: 1, stack: 1),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF4E7DB4,
      ColorChannel.bottomMetal: 0xFFC0C2C8,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('Forest', {
        ColorChannel.bottom: 0xFF2E6B4C,
        ColorChannel.bottomMetal: 0xFFE0C080,
      }),
      Colorway('Grape', {
        ColorChannel.bottom: 0xFF6B4AA6,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Black', {
        ColorChannel.bottom: 0xFF36373E,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_barrel',
    slot: PartSlot.bottom,
    label: 'Barrel jeans, wide cuffs',
    cut: LowBottomCut(LowLegCuts.barrelCuff),
    paint: LowBottomPaint(
      const LowTrousers(sewn: {LowSewn.kneeDarts}, fade: 0.8, folds: 0.9),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF7FA0BE,
      ColorChannel.bottomTrim: 0xFFA9C1D4,
      ColorChannel.bottomMetal: 0xFFC0C2C8,
    },
    names: const {
      ColorChannel.bottomTrim: 'Cuffs',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Ochre and teal', {
        ColorChannel.bottom: 0xFFC98A2C,
        ColorChannel.bottomTrim: 0xFF1F7F80,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Rose and red', {
        ColorChannel.bottom: 0xFFE29AA6,
        ColorChannel.bottomTrim: 0xFFB82A3A,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Ink and sky', {
        ColorChannel.bottom: 0xFF28304E,
        ColorChannel.bottomTrim: 0xFF8FC4E8,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_skinny',
    slot: PartSlot.bottom,
    label: 'Skinny jeans',
    cut: LowBottomCut(LowLegCuts.skinny, loose: false, rise: 0.01),
    paint: LowBottomPaint(
      const LowTrousers(fade: 0.25, folds: 0.2),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF232328,
      ColorChannel.bottomMetal: 0xFFC0C2C8,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('Electric blue', {
        ColorChannel.bottom: 0xFF2348D0,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Red', {
        ColorChannel.bottom: 0xFFC02430,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Acid green', {
        ColorChannel.bottom: 0xFF9BD12E,
        ColorChannel.bottomMetal: 0xFF303030,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_pleated',
    slot: PartSlot.bottom,
    label: 'Pleated tapered trousers',
    cut: LowBottomCut(LowLegCuts.pleated, rise: 0.055),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        sewn: {LowSewn.pleats},
        folds: 0.7,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF9A3A52,
      ColorChannel.bottomMetal: 0xFFD8C090,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('Marigold', {
        ColorChannel.bottom: 0xFFE2A02A,
        ColorChannel.bottomMetal: 0xFF5A3A1E,
      }),
      Colorway('Peacock', {
        ColorChannel.bottom: 0xFF176A78,
        ColorChannel.bottomMetal: 0xFFE8D8A0,
      }),
      Colorway('Pistachio', {
        ColorChannel.bottom: 0xFFA9C27C,
        ColorChannel.bottomMetal: 0xFF6A5A3A,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_cargo_baggy',
    slot: PartSlot.bottom,
    label: 'Baggy cargo jeans',
    cut: LowBottomCut(LowLegCuts.puddle),
    paint: LowBottomPaint(
      const LowTrousers(
        waist: LowWaist.drawstring,
        sewn: {LowSewn.cargo},
        fade: 0.35,
        folds: 0.9,
        stack: 0.7,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF2B3D74,
      ColorChannel.bottomMetal: 0xFFF0EEE6,
    },
    names: const {ColorChannel.bottomMetal: 'Drawstring, button'},
    colorways: const [
      Colorway('Brick', {
        ColorChannel.bottom: 0xFF9A3E2A,
        ColorChannel.bottomMetal: 0xFFF6E8C8,
      }),
      Colorway('Sage', {
        ColorChannel.bottom: 0xFF7F9A78,
        ColorChannel.bottomMetal: 0xFFF6F1DE,
      }),
      Colorway('Graphite and lime', {
        ColorChannel.bottom: 0xFF3E4048,
        ColorChannel.bottomMetal: 0xFFB4E838,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_straight',
    slot: PartSlot.bottom,
    label: 'Straight jeans',
    cut: LowBottomCut(LowLegCuts.straight, rise: 0.02),
    paint: LowBottomPaint(
      const LowTrousers(fade: 1, folds: 0.5, stack: 0.3),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF6C94C0,
      ColorChannel.bottomMetal: 0xFFB99A60,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('Clay', {
        ColorChannel.bottom: 0xFFB8654A,
        ColorChannel.bottomMetal: 0xFFE8D0A0,
      }),
      Colorway('Turquoise', {
        ColorChannel.bottom: 0xFF2FA0A8,
        ColorChannel.bottomMetal: 0xFFF0E0B0,
      }),
      Colorway('Ecru', {
        ColorChannel.bottom: 0xFFDCD2BC,
        ColorChannel.bottomMetal: 0xFF7A6040,
      }),
    ],
  ),
  LowPart(
    id: 'low_khakis_loose',
    slot: PartSlot.bottom,
    label: 'Loose khakis',
    cut: LowBottomCut(LowLegCuts.loose, rise: 0.01),
    paint: LowBottomPaint(
      const LowTrousers(cloth: LowCloth.twill, sewn: {}, folds: 1, stack: 0.4),
    ),
    own: const {
      ColorChannel.bottom: 0xFFA8946E,
      ColorChannel.bottomMetal: 0xFF6A5A40,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('Brick red', {
        ColorChannel.bottom: 0xFF9C3B30,
        ColorChannel.bottomMetal: 0xFFE8D0A0,
      }),
      Colorway('Slate', {
        ColorChannel.bottom: 0xFF55667E,
        ColorChannel.bottomMetal: 0xFFD0D2D8,
      }),
      Colorway('Pea', {
        ColorChannel.bottom: 0xFF8A9A48,
        ColorChannel.bottomMetal: 0xFF4A4030,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_long',
    slot: PartSlot.bottom,
    label: 'Long pleated denim shorts',
    cut: LowBottomCut(LowLegCuts.longShorts, rise: 0.01),
    paint: LowBottomPaint(
      const LowTrousers(sewn: {LowSewn.pleats}, fade: 0.6, folds: 0.9),
    ),
    own: const {
      ColorChannel.bottom: 0xFF5E8AB8,
      ColorChannel.bottomMetal: 0xFFC0C2C8,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('Papaya', {
        ColorChannel.bottom: 0xFFF2814E,
        ColorChannel.bottomMetal: 0xFFF0E0C0,
      }),
      Colorway('Jungle', {
        ColorChannel.bottom: 0xFF2F7A4E,
        ColorChannel.bottomMetal: 0xFFF0E0C0,
      }),
      Colorway('Black', {
        ColorChannel.bottom: 0xFF33343B,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_curved',
    slot: PartSlot.bottom,
    label: 'Curved-seam balloon jeans',
    cut: LowBottomCut(LowLegCuts.curved),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.curve},
        stitch: true,
        fade: 0.45,
        folds: 0.7,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF232C44,
      ColorChannel.bottomTrim: 0xFFD08A3C,
      ColorChannel.bottomMetal: 0xFFC08A48,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Black and lime', {
        ColorChannel.bottom: 0xFF25262B,
        ColorChannel.bottomTrim: 0xFFA8E03A,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
      Colorway('Teal and pink', {
        ColorChannel.bottom: 0xFF145E66,
        ColorChannel.bottomTrim: 0xFFFF8AB8,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Cream and red', {
        ColorChannel.bottom: 0xFFE6DCC2,
        ColorChannel.bottomTrim: 0xFFC8342E,
        ColorChannel.bottomMetal: 0xFF8A5A30,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_carpenter',
    slot: PartSlot.bottom,
    label: 'Loose carpenter jeans',
    cut: LowBottomCut(LowLegCuts.loose),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.hammer},
        stitch: true,
        fade: 0.5,
        folds: 0.8,
        stack: 0.8,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF24406A,
      ColorChannel.bottomTrim: 0xFFC89A5C,
      ColorChannel.bottomMetal: 0xFFC08A48,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Duck brown', {
        ColorChannel.bottom: 0xFF9C6A3A,
        ColorChannel.bottomTrim: 0xFFF0D8A0,
        ColorChannel.bottomMetal: 0xFFC08A48,
      }),
      Colorway('Purple and yellow', {
        ColorChannel.bottom: 0xFF4C2E86,
        ColorChannel.bottomTrim: 0xFFF2D23A,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('White and blue', {
        ColorChannel.bottom: 0xFFE4E4E0,
        ColorChannel.bottomTrim: 0xFF2A54B8,
        ColorChannel.bottomMetal: 0xFF9A9CA4,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_cutoff',
    slot: PartSlot.bottom,
    label: 'Cut-off shorts',
    cut: LowBottomCut(LowLegCuts.cutoffs, loose: false, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(sewn: {LowSewn.frayed}, fade: 0.9, folds: 0.2),
    ),
    own: const {
      ColorChannel.bottom: 0xFF7FA3C8,
      ColorChannel.bottomMetal: 0xFFB99A60,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('White', {
        ColorChannel.bottom: 0xFFE8E8EA,
        ColorChannel.bottomMetal: 0xFFB0B2B8,
      }),
      Colorway('Hot coral', {
        ColorChannel.bottom: 0xFFF4634E,
        ColorChannel.bottomMetal: 0xFFF0E0B0,
      }),
      Colorway('Washed black', {
        ColorChannel.bottom: 0xFF3C3D45,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_wet_hem',
    slot: PartSlot.bottom,
    label: 'Wide jeans, wet frayed hems',
    cut: LowBottomCut(LowLegCuts.wide),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.shinPocket, LowSewn.wetHem, LowSewn.frayed},
        fade: 0.6,
        folds: 0.9,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF7088A4,
      ColorChannel.bottomMetal: 0xFFB0B4BC,
    },
    names: const {ColorChannel.bottomMetal: 'Buttons'},
    colorways: const [
      Colorway('Fern', {
        ColorChannel.bottom: 0xFF6E9A6A,
        ColorChannel.bottomMetal: 0xFFE0D0A0,
      }),
      Colorway('Dusty rose', {
        ColorChannel.bottom: 0xFFC08A92,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
    ],
  ),
  LowPart(
    id: 'low_flares_eyelet',
    slot: PartSlot.bottom,
    label: 'Eyelet flares, zipped hems',
    cut: LowBottomCut(LowLegCuts.flare, loose: false),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        sewn: {LowSewn.eyelets, LowSewn.zips},
        folds: 0.6,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF202024,
      ColorChannel.bottomMetal: 0xFFCDD0D6,
    },
    names: const {ColorChannel.bottomMetal: 'Metal'},
    colorways: const [
      Colorway('Blood red', {
        ColorChannel.bottom: 0xFF7A1420,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
      Colorway('Poison green', {
        ColorChannel.bottom: 0xFF3E8A2A,
        ColorChannel.bottomMetal: 0xFFE0E0E0,
      }),
      Colorway('Ultraviolet', {
        ColorChannel.bottom: 0xFF4A24A0,
        ColorChannel.bottomMetal: 0xFFE8C860,
      }),
    ],
  ),
  LowPart(
    id: 'low_leggings_slashed',
    slot: PartSlot.bottom,
    label: 'Slashed tie-dye leggings',
    cut: LowBottomCut(LowLegCuts.leggings, loose: false, rise: 0.06),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.marble,
        waist: LowWaist.elastic,
        sewn: {LowSewn.slashes},
        folds: 0.1,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF1B1B20,
      ColorChannel.bottomTrim: 0xFFA9ADB6,
    },
    names: const {ColorChannel.bottomTrim: 'Dye'},
    colorways: const [
      Colorway('Hot pink smoke', {
        ColorChannel.bottom: 0xFF2A1230,
        ColorChannel.bottomTrim: 0xFFFF5FAE,
      }),
      Colorway('Lagoon', {
        ColorChannel.bottom: 0xFF0E3A4A,
        ColorChannel.bottomTrim: 0xFF5CE0D0,
      }),
      Colorway('Ember', {
        ColorChannel.bottom: 0xFF3A1410,
        ColorChannel.bottomTrim: 0xFFFF9A3C,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_strapped',
    slot: PartSlot.bottom,
    label: 'Wide strapped trousers',
    cut: LowBottomCut(LowLegCuts.puddle),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        sewn: {LowSewn.straps, LowSewn.kneeZip},
        stitch: true,
        folds: 0.9,
        stack: 0.5,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF222226,
      ColorChannel.bottomTrim: 0xFFB0303A,
      ColorChannel.bottomMetal: 0xFFCDD0D6,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Metal',
    },
    colorways: const [
      Colorway('Black and acid', {
        ColorChannel.bottom: 0xFF222226,
        ColorChannel.bottomTrim: 0xFFB4F030,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
      Colorway('Purple and black', {
        ColorChannel.bottom: 0xFF5A2E90,
        ColorChannel.bottomTrim: 0xFF18181C,
        ColorChannel.bottomMetal: 0xFFE0E0E6,
      }),
      Colorway('Bone and red', {
        ColorChannel.bottom: 0xFFDAD2C2,
        ColorChannel.bottomTrim: 0xFFC02430,
        ColorChannel.bottomMetal: 0xFF8A8C94,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_patched_skinny',
    slot: PartSlot.bottom,
    label: 'Skinny jeans, badges and rips',
    cut: LowBottomCut(LowLegCuts.skinny, loose: false),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.badges, LowSewn.rips},
        fade: 0.2,
        folds: 0.2,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF232328,
      ColorChannel.bottomTrim: 0xFF17171B,
      ColorChannel.bottomMetal: 0xFFE85A9A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Badge pattern',
      ColorChannel.bottomMetal: 'Badge edges',
    },
    colorways: const [
      Colorway('Plum and lime', {
        ColorChannel.bottom: 0xFF4A2050,
        ColorChannel.bottomTrim: 0xFF2A5A1E,
        ColorChannel.bottomMetal: 0xFFB4F030,
      }),
      Colorway('Red and black', {
        ColorChannel.bottom: 0xFFA81E2C,
        ColorChannel.bottomTrim: 0xFF17171B,
        ColorChannel.bottomMetal: 0xFFF2F2F2,
      }),
    ],
  ),
  LowPart(
    id: 'low_flares_frayed',
    slot: PartSlot.bottom,
    label: 'Frayed-edge cargo flares',
    cut: LowBottomCut(LowLegCuts.bigFlare, loose: false, rise: 0.01),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {
          LowSewn.frayLines,
          LowSewn.shinPocket,
          LowSewn.eyelets,
          LowSewn.frayed,
        },
        fade: 0.85,
        folds: 0.6,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF6A6C72,
      ColorChannel.bottomMetal: 0xFFCDD0D6,
    },
    names: const {ColorChannel.bottomMetal: 'Metal'},
    colorways: const [
      Colorway('Toxic', {
        ColorChannel.bottom: 0xFF7A8A2A,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
      Colorway('Faded violet', {
        ColorChannel.bottom: 0xFF74609A,
        ColorChannel.bottomMetal: 0xFFE0E0E6,
      }),
      Colorway('Desert', {
        ColorChannel.bottom: 0xFFA8845A,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_shredded',
    slot: PartSlot.bottom,
    label: 'Shredded skinny jeans',
    cut: LowBottomCut(LowLegCuts.skinny, loose: false),
    paint: LowBottomPaint(
      const LowTrousers(sewn: {LowSewn.shreds}, fade: 0.2, folds: 0.2),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF212126,
      ColorChannel.bottomMetal: 0xFFA8885A,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('Crimson', {
        ColorChannel.bottom: 0xFF8E1626,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
      Colorway('White', {
        ColorChannel.bottom: 0xFFD8DADE,
        ColorChannel.bottomMetal: 0xFF9A9CA4,
      }),
      Colorway('Cobalt', {
        ColorChannel.bottom: 0xFF2348A8,
        ColorChannel.bottomMetal: 0xFFD8DADF,
      }),
    ],
  ),
  LowPart(
    id: 'low_leggings_hearts',
    slot: PartSlot.bottom,
    label: 'Heart leggings',
    cut: LowBottomCut(LowLegCuts.leggings, loose: false, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.elastic,
        sewn: {LowSewn.hearts},
        folds: 0.15,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF1A1A1F,
      ColorChannel.bottomTrim: 0xFFF48AB4,
      ColorChannel.bottomMetal: 0xFFF4F4F6,
    },
    names: const {
      ColorChannel.bottomTrim: 'Hearts',
      ColorChannel.bottomMetal: 'Dots',
    },
    colorways: const [
      Colorway('Mint and red', {
        ColorChannel.bottom: 0xFFBFEBDA,
        ColorChannel.bottomTrim: 0xFFE0304A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Violet and gold', {
        ColorChannel.bottom: 0xFF4A2A90,
        ColorChannel.bottomTrim: 0xFFF6C83A,
        ColorChannel.bottomMetal: 0xFFF6E9B0,
      }),
    ],
  ),
  LowPart(
    id: 'low_leggings_hooped',
    slot: PartSlot.bottom,
    label: 'Striped leggings',
    cut: LowBottomCut(LowLegCuts.leggings, loose: false, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.elastic,
        sewn: {LowSewn.hoops},
        folds: 0.15,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF1A1A1F,
      ColorChannel.bottomTrim: 0xFFF48AB4,
    },
    names: const {ColorChannel.bottomTrim: 'Stripes'},
    colorways: const [
      Colorway('Forest and orange', {
        ColorChannel.bottom: 0xFF1E4A36,
        ColorChannel.bottomTrim: 0xFFF58A2C,
      }),
      Colorway('Purple and lime', {
        ColorChannel.bottom: 0xFF4A2A90,
        ColorChannel.bottomTrim: 0xFFB4E838,
      }),
    ],
  ),
  LowPart(
    id: 'low_track_blocks',
    slot: PartSlot.bottom,
    label: 'Colour-block track trousers',
    cut: LowBottomCut(LowLegCuts.gathered, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.drawstring,
        sewn: {LowSewn.blocks},
        folds: 1,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF1893A6,
      ColorChannel.bottomTrim: 0xFFDB2A92,
      ColorChannel.bottomMetal: 0xFF6E3AB0,
    },
    names: const {
      ColorChannel.bottomTrim: 'Upper block',
      ColorChannel.bottomMetal: 'Lower block, cord',
    },
    colorways: const [
      Colorway('Sunset', {
        ColorChannel.bottom: 0xFFF2662A,
        ColorChannel.bottomTrim: 0xFFF9C83A,
        ColorChannel.bottomMetal: 0xFF8A1F5A,
      }),
      Colorway('Lime and navy', {
        ColorChannel.bottom: 0xFF24306A,
        ColorChannel.bottomTrim: 0xFFB4E838,
        ColorChannel.bottomMetal: 0xFFF4F4F0,
      }),
      Colorway('Coral reef', {
        ColorChannel.bottom: 0xFFF6837A,
        ColorChannel.bottomTrim: 0xFF1FA9A0,
        ColorChannel.bottomMetal: 0xFFF8E7B0,
      }),
    ],
  ),
  LowPart(
    id: 'low_leggings_animal',
    slot: PartSlot.bottom,
    label: 'Animal patch leggings',
    cut: LowBottomCut(LowLegCuts.leggings, loose: false, rise: 0.055),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.animal,
        waist: LowWaist.elastic,
        folds: 0.1,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF35B56A,
      ColorChannel.bottomTrim: 0xFFF2E07A,
      ColorChannel.bottomMetal: 0xFFE0487E,
    },
    names: const {
      ColorChannel.bottom: 'First hide',
      ColorChannel.bottomTrim: 'Second hide',
      ColorChannel.bottomMetal: 'Third hide',
    },
    colorways: const [
      Colorway('Neon night', {
        ColorChannel.bottom: 0xFF28C8D8,
        ColorChannel.bottomTrim: 0xFFF65AB8,
        ColorChannel.bottomMetal: 0xFFB4F030,
      }),
      Colorway('Warm', {
        ColorChannel.bottom: 0xFFE8742A,
        ColorChannel.bottomTrim: 0xFFF2C46A,
        ColorChannel.bottomMetal: 0xFFC0302C,
      }),
    ],
  ),
  LowPart(
    id: 'low_cargos_strings',
    slot: PartSlot.bottom,
    label: 'Wide cargos, hanging cords',
    cut: LowBottomCut(LowLegCuts.puddle, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        waist: LowWaist.drawstring,
        sewn: {LowSewn.cargo, LowSewn.strings},
        folds: 1,
        stack: 1,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFD9A3B4,
      ColorChannel.bottomMetal: 0xFFE8BCC8,
    },
    names: const {ColorChannel.bottomMetal: 'Drawstring, buttons'},
    colorways: const [
      Colorway('Black', {
        ColorChannel.bottom: 0xFF232327,
        ColorChannel.bottomMetal: 0xFF3A3A40,
      }),
      Colorway('Pistachio', {
        ColorChannel.bottom: 0xFFA9C98A,
        ColorChannel.bottomMetal: 0xFFE4F0D0,
      }),
      Colorway('Tangerine', {
        ColorChannel.bottom: 0xFFF08A3A,
        ColorChannel.bottomMetal: 0xFFFCE0B8,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_pleated_belted',
    slot: PartSlot.bottom,
    label: 'Pleated jeans, belted, pinrolled',
    cut: LowBottomCut(LowLegCuts.pinroll, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        waist: LowWaist.belted,
        sewn: {LowSewn.pleats},
        fade: 0.9,
        folds: 0.6,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF86A8CC,
      ColorChannel.bottomTrim: 0xFFC2D4E4,
      ColorChannel.bottomMetal: 0xFFC4C6CC,
    },
    names: const {
      ColorChannel.bottomTrim: 'Pinroll',
      ColorChannel.bottomMetal: 'Buckle',
    },
    colorways: const [
      Colorway('Butter', {
        ColorChannel.bottom: 0xFFEBD58A,
        ColorChannel.bottomTrim: 0xFFF8EFCB,
        ColorChannel.bottomMetal: 0xFFB08A4A,
      }),
      Colorway('Jade', {
        ColorChannel.bottom: 0xFF3A9A80,
        ColorChannel.bottomTrim: 0xFFB4E0D2,
        ColorChannel.bottomMetal: 0xFFE8D080,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_sailor',
    slot: PartSlot.bottom,
    label: 'High sailor shorts, striped edges',
    cut: LowBottomCut(LowLegCuts.hotShorts, loose: false, rise: 0.07),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        waist: LowWaist.elastic,
        sewn: {LowSewn.piped},
        fade: 0.1,
        folds: 0.25,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFF1F1F3,
      ColorChannel.bottomTrim: 0xFF2B3A78,
    },
    names: const {ColorChannel.bottomTrim: 'Stripes'},
    colorways: const [
      Colorway('Navy and white', {
        ColorChannel.bottom: 0xFF232C56,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
      }),
      Colorway('Mint and coral', {
        ColorChannel.bottom: 0xFFBDF0DA,
        ColorChannel.bottomTrim: 0xFFFF6A55,
      }),
      Colorway('Grape and yellow', {
        ColorChannel.bottom: 0xFF6A3AA0,
        ColorChannel.bottomTrim: 0xFFFFE24A,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_tartan',
    slot: PartSlot.bottom,
    label: 'Cropped tartan trousers',
    cut: LowBottomCut(LowLegCuts.taperedCrop, loose: false, rise: 0.06),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.check,
        waist: LowWaist.fly,
        sewn: {LowSewn.pleats},
        fade: 0,
        folds: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF8A1C2C,
      ColorChannel.bottomTrim: 0xFF1E2244,
      ColorChannel.bottomMetal: 0xFFB84A50,
    },
    names: const {
      ColorChannel.bottomTrim: 'First check',
      ColorChannel.bottomMetal: 'Second check',
    },
    colorways: const [
      Colorway('Lime and purple', {
        ColorChannel.bottom: 0xFFA8D83C,
        ColorChannel.bottomTrim: 0xFF5A2E8C,
        ColorChannel.bottomMetal: 0xFFF4FFD8,
      }),
      Colorway('Black and white', {
        ColorChannel.bottom: 0xFF26262B,
        ColorChannel.bottomTrim: 0xFFF4F4F4,
        ColorChannel.bottomMetal: 0xFF8C9099,
      }),
      Colorway('Blue and yellow', {
        ColorChannel.bottom: 0xFF2350A8,
        ColorChannel.bottomTrim: 0xFFFFD23F,
        ColorChannel.bottomMetal: 0xFF0F2450,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_sweat',
    slot: PartSlot.bottom,
    label: 'Baggy sweatpants',
    cut: LowBottomCut(LowLegCuts.puddle, rise: 0.01),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.drawstring,
        fade: 0,
        folds: 1,
        stack: 0.8,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFF03A9A,
      ColorChannel.bottomTrim: 0xFFFF8CC4,
      ColorChannel.bottomMetal: 0xFFF4F4F4,
    },
    names: const {
      ColorChannel.bottomTrim: 'Waistband',
      ColorChannel.bottomMetal: 'Cord',
    },
    colorways: const [
      Colorway('Grey marl', {
        ColorChannel.bottom: 0xFFA8ABB2,
        ColorChannel.bottomTrim: 0xFFC4C6CC,
        ColorChannel.bottomMetal: 0xFFF4F4F4,
      }),
      Colorway('Lime', {
        ColorChannel.bottom: 0xFFB8E23C,
        ColorChannel.bottomTrim: 0xFFD8F47A,
        ColorChannel.bottomMetal: 0xFF2A2A30,
      }),
      Colorway('Royal', {
        ColorChannel.bottom: 0xFF2A44C0,
        ColorChannel.bottomTrim: 0xFF5A78F0,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_flight',
    slot: PartSlot.bottom,
    label: 'Flying suit trousers',
    cut: LowBottomCut(LowLegCuts.gathered, rise: 0.055),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        waist: LowWaist.elastic,
        sewn: {LowSewn.shinPocket, LowSewn.kneeSeam},
        fade: 0.2,
        folds: 0.9,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF8A7A3E,
      ColorChannel.bottomMetal: 0xFFB8A878,
    },
    names: const {ColorChannel.bottomMetal: 'Zips'},
    colorways: const [
      Colorway('Rescue orange', {
        ColorChannel.bottom: 0xFFF0682A,
        ColorChannel.bottomMetal: 0xFFD4D8E0,
      }),
      Colorway('Dusty pink', {
        ColorChannel.bottom: 0xFFE0A0B0,
        ColorChannel.bottomMetal: 0xFFF0E8E0,
      }),
      Colorway('Night blue', {
        ColorChannel.bottom: 0xFF28305E,
        ColorChannel.bottomMetal: 0xFFD4D8E0,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_gym',
    slot: PartSlot.bottom,
    label: 'Short gym shorts, side panels',
    cut: LowBottomCut(LowLegCuts.hotShorts, loose: false, rise: 0.02),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.drawstring,
        sewn: {LowSewn.sides, LowSewn.band},
        fade: 0,
        folds: 0.2,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF22232A,
      ColorChannel.bottomTrim: 0xFFF4F4F4,
      ColorChannel.bottomMetal: 0xFFF4F4F4,
    },
    names: const {
      ColorChannel.bottomTrim: 'Waistband and sides',
      ColorChannel.bottomMetal: 'Cord',
    },
    colorways: const [
      Colorway('Hot pink and black', {
        ColorChannel.bottom: 0xFFF0389A,
        ColorChannel.bottomTrim: 0xFF22232A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Aqua and orange', {
        ColorChannel.bottom: 0xFF25B2B0,
        ColorChannel.bottomTrim: 0xFFFF8A2B,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Violet and lime', {
        ColorChannel.bottom: 0xFF5A35A8,
        ColorChannel.bottomTrim: 0xFFC4F03C,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_striped',
    slot: PartSlot.bottom,
    label: 'Wide jeans, a stripe down each side',
    cut: LowBottomCut(LowLegCuts.wide),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.sides, LowSewn.kneeSeam},
        stitch: true,
        fade: 1.1,
        folds: 0.6,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF4A6272,
      ColorChannel.bottomTrim: 0xFFE8DCC4,
      ColorChannel.bottomMetal: 0xFFC89A48,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stripe and stitching',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Black, red stripe', {
        ColorChannel.bottom: 0xFF34363E,
        ColorChannel.bottomTrim: 0xFFE0283A,
        ColorChannel.bottomMetal: 0xFFD4D8E0,
      }),
      Colorway('Blue, lemon stripe', {
        ColorChannel.bottom: 0xFF2E5AA0,
        ColorChannel.bottomTrim: 0xFFFFE04A,
        ColorChannel.bottomMetal: 0xFFD4D8E0,
      }),
      Colorway('Pink, white stripe', {
        ColorChannel.bottom: 0xFFF08AB0,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
        ColorChannel.bottomMetal: 0xFFE6B740,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_plaid_huge',
    slot: PartSlot.bottom,
    label: 'Huge plaid trousers',
    cut: LowBottomCut(LowLegCuts.curved, rise: 0.02),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.check,
        waist: LowWaist.elastic,
        fade: 0,
        folds: 0.8,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFF2F2F4,
      ColorChannel.bottomTrim: 0xFF26345E,
      ColorChannel.bottomMetal: 0xFF7A8CB8,
    },
    names: const {
      ColorChannel.bottomTrim: 'First check',
      ColorChannel.bottomMetal: 'Second check',
    },
    colorways: const [
      Colorway('Orange and purple', {
        ColorChannel.bottom: 0xFFFF9A3C,
        ColorChannel.bottomTrim: 0xFF4A2478,
        ColorChannel.bottomMetal: 0xFFFFE08A,
      }),
      Colorway('Green and pink', {
        ColorChannel.bottom: 0xFF1F7A4C,
        ColorChannel.bottomTrim: 0xFFFF8CC0,
        ColorChannel.bottomMetal: 0xFF0E3A26,
      }),
      Colorway('Black and yellow', {
        ColorChannel.bottom: 0xFF26262B,
        ColorChannel.bottomTrim: 0xFFFFD23F,
        ColorChannel.bottomMetal: 0xFF7A7A80,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_leopard',
    slot: PartSlot.bottom,
    label: 'Wide leopard trousers',
    cut: LowBottomCut(LowLegCuts.puddle, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.leopard,
        waist: LowWaist.elastic,
        fade: 0,
        folds: 0.8,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF1F9A7A,
      ColorChannel.bottomTrim: 0xFF0C2A26,
      ColorChannel.bottomMetal: 0xFF126A5A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Rings',
      ColorChannel.bottomMetal: 'Inside the rings',
    },
    colorways: const [
      Colorway('Tan', {
        ColorChannel.bottom: 0xFFD8A860,
        ColorChannel.bottomTrim: 0xFF2A1A14,
        ColorChannel.bottomMetal: 0xFFA8703A,
      }),
      Colorway('Hot pink', {
        ColorChannel.bottom: 0xFFFF5BA8,
        ColorChannel.bottomTrim: 0xFF2A1024,
        ColorChannel.bottomMetal: 0xFFB8286E,
      }),
      Colorway('Violet', {
        ColorChannel.bottom: 0xFFB49AE8,
        ColorChannel.bottomTrim: 0xFF2E1A5A,
        ColorChannel.bottomMetal: 0xFF7A5AC8,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_board',
    slot: PartSlot.bottom,
    label: 'Chequerboard knit shorts',
    cut: LowBottomCut(LowLegCuts.hotShorts, loose: false, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.board,
        waist: LowWaist.elastic,
        fade: 0,
        folds: 0.2,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF26262B,
      ColorChannel.bottomTrim: 0xFFF6F2E6,
    },
    names: const {ColorChannel.bottomTrim: 'Second squares'},
    colorways: const [
      Colorway('Pink and red', {
        ColorChannel.bottom: 0xFFFFB4D0,
        ColorChannel.bottomTrim: 0xFFD8202E,
      }),
      Colorway('Lime and violet', {
        ColorChannel.bottom: 0xFFC4F03C,
        ColorChannel.bottomTrim: 0xFF5A2EA8,
      }),
      Colorway('Sky and brown', {
        ColorChannel.bottom: 0xFFA9D8F4,
        ColorChannel.bottomTrim: 0xFF6A3A22,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_gathered',
    slot: PartSlot.bottom,
    label: 'Huge gathered trousers',
    cut: LowBottomCut(LowLegCuts.balloonIn, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        waist: LowWaist.elastic,
        fade: 0,
        folds: 1.5,
      ),
    ),
    own: const {ColorChannel.bottom: 0xFFA8966A},
    names: const {},
    colorways: const [
      Colorway('Cobalt', {ColorChannel.bottom: 0xFF2A4AC8}),
      Colorway('Raspberry', {ColorChannel.bottom: 0xFFC82A6A}),
      Colorway('Mint', {ColorChannel.bottom: 0xFF8ADCC0}),
    ],
  ),
  LowPart(
    id: 'low_trousers_linen',
    slot: PartSlot.bottom,
    label: 'Wide linen trousers',
    cut: LowBottomCut(LowLegCuts.puddle, rise: 0.045),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        waist: LowWaist.fly,
        sewn: {LowSewn.pleats},
        fade: 0,
        folds: 0.7,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFA8965A,
      ColorChannel.bottomMetal: 0xFF4A3A24,
    },
    names: const {ColorChannel.bottomMetal: 'Button'},
    colorways: const [
      Colorway('Coral', {
        ColorChannel.bottom: 0xFFF2785A,
        ColorChannel.bottomMetal: 0xFFFFF0DC,
      }),
      Colorway('Ink', {
        ColorChannel.bottom: 0xFF22264A,
        ColorChannel.bottomMetal: 0xFF3CD0C4,
      }),
      Colorway('Pistachio', {
        ColorChannel.bottom: 0xFFBFE08A,
        ColorChannel.bottomMetal: 0xFF5A1E54,
      }),
    ],
  ),
];
