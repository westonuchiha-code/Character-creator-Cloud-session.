// The low-poly figures' work, uniform, night and swimming trousers and
// shorts, from the owner's photos: as `low_trousers.dart`'s, to go with
// `low_photo_tops.dart`.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

final lowPhotoBottoms = <LowPart>[
  LowPart(
    id: 'low_trousers_chef',
    slot: PartSlot.bottom,
    label: 'Checked kitchen trousers',
    cut: LowBottomCut(LowLegCuts.loose, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.gingham,
        at: 0.0135,
        waist: LowWaist.elastic,
        folds: 0.8,
        stack: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFF2F2F0,
      ColorChannel.bottomTrim: 0xFF2A2A30,
    },
    names: const {ColorChannel.bottomTrim: 'Checks'},
    colorways: const [
      Colorway('Tomato', {
        ColorChannel.bottom: 0xFFFFF4EC,
        ColorChannel.bottomTrim: 0xFFD02A2A,
      }),
      Colorway('Mint and plum', {
        ColorChannel.bottom: 0xFFD8F6E8,
        ColorChannel.bottomTrim: 0xFF6A2A5E,
      }),
      Colorway('Butter and blue', {
        ColorChannel.bottom: 0xFFFFF2B8,
        ColorChannel.bottomTrim: 0xFF2A5AB8,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_scrubs',
    slot: PartSlot.bottom,
    label: 'Scrubs trousers, drawstring',
    cut: LowBottomCut(LowLegCuts.straight, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.drawstring,
        folds: 1,
        stack: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF2F8A96,
      ColorChannel.bottomMetal: 0xFFE8F4F4,
    },
    names: const {ColorChannel.bottomMetal: 'Drawstring'},
    colorways: const [
      Colorway('Raspberry', {
        ColorChannel.bottom: 0xFFC83A6E,
        ColorChannel.bottomMetal: 0xFFFFE4EE,
      }),
      Colorway('Grape', {
        ColorChannel.bottom: 0xFF6A4AA8,
        ColorChannel.bottomMetal: 0xFFF0E8FF,
      }),
      Colorway('Lime', {
        ColorChannel.bottom: 0xFF9ACC4A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
    ],
  ),
  LowPart(
    id: 'low_dungarees_canvas',
    slot: PartSlot.bottom,
    label: 'Canvas work dungarees, double knees',
    cut: LowBottomCut(LowLegCuts.straight, rise: 0.05, bib: true),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        waist: LowWaist.bib,
        sewn: {LowSewn.kneePanels, LowSewn.hammer},
        stitch: true,
        folds: 0.8,
        stack: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFB8884E,
      ColorChannel.bottomTrim: 0xFFF0DCB0,
      ColorChannel.bottomMetal: 0xFFC89A3A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Buckles and buttons',
    },
    colorways: const [
      Colorway('Grey and orange', {
        ColorChannel.bottom: 0xFF8A8E96,
        ColorChannel.bottomTrim: 0xFFFF7A2A,
        ColorChannel.bottomMetal: 0xFFFF7A2A,
      }),
      Colorway('Forest and pink', {
        ColorChannel.bottom: 0xFF2A5A40,
        ColorChannel.bottomTrim: 0xFFFFA0C0,
        ColorChannel.bottomMetal: 0xFFE8D8B0,
      }),
      Colorway('Aubergine and gold', {
        ColorChannel.bottom: 0xFF4E2A5A,
        ColorChannel.bottomTrim: 0xFFF0C050,
        ColorChannel.bottomMetal: 0xFFF0C050,
      }),
    ],
  ),
  LowPart(
    id: 'low_dungarees_blocks',
    slot: PartSlot.bottom,
    label: 'Dungarees pieced in three colours',
    cut: LowBottomCut(LowLegCuts.loose, rise: 0.05, bib: true),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        waist: LowWaist.bib,
        sewn: {LowSewn.sideBlock},
        folds: 0.8,
        stack: 0.5,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF2A8A4A,
      ColorChannel.bottomTrim: 0xFFF8C81E,
      ColorChannel.bottomMetal: 0xFFD8282E,
    },
    names: const {
      ColorChannel.bottomTrim: 'Outsides',
      ColorChannel.bottomMetal: 'Piping and buttons',
    },
    colorways: const [
      Colorway('Sky, navy and red', {
        ColorChannel.bottom: 0xFF5AB0E8,
        ColorChannel.bottomTrim: 0xFF22305A,
        ColorChannel.bottomMetal: 0xFFE8383A,
      }),
      Colorway('Pink, plum and lime', {
        ColorChannel.bottom: 0xFFFF8AB8,
        ColorChannel.bottomTrim: 0xFF6A2A6A,
        ColorChannel.bottomMetal: 0xFFC4F03C,
      }),
      Colorway('Orange, cream and teal', {
        ColorChannel.bottom: 0xFFF0762A,
        ColorChannel.bottomTrim: 0xFFFFF0D0,
        ColorChannel.bottomMetal: 0xFF12808A,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_camo',
    slot: PartSlot.bottom,
    label: 'Camouflaged field trousers',
    cut: LowBottomCut(LowLegCuts.tied, rise: 0.02),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.camo,
        sewn: {LowSewn.cargo},
        folds: 0.7,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFA8A078,
      ColorChannel.bottomTrim: 0xFF6A6E44,
      ColorChannel.bottomMetal: 0xFF4A4030,
    },
    names: const {
      ColorChannel.bottomTrim: 'First patches',
      ColorChannel.bottomMetal: 'Second patches, buttons',
    },
    colorways: const [
      Colorway('Candy camo', {
        ColorChannel.bottom: 0xFFF9B4D0,
        ColorChannel.bottomTrim: 0xFFE85A9A,
        ColorChannel.bottomMetal: 0xFF8A2A6A,
      }),
      Colorway('Lagoon camo', {
        ColorChannel.bottom: 0xFF8AD8D8,
        ColorChannel.bottomTrim: 0xFF2A8AA8,
        ColorChannel.bottomMetal: 0xFF1E3A6A,
      }),
      Colorway('Tangerine camo', {
        ColorChannel.bottom: 0xFFFFC27A,
        ColorChannel.bottomTrim: 0xFFF0762A,
        ColorChannel.bottomMetal: 0xFF8A3A1E,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_uniform',
    slot: PartSlot.bottom,
    label: 'Uniform trousers, side stripe',
    cut: LowBottomCut(LowLegCuts.pleated, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        sewn: {LowSewn.dressStripe, LowSewn.pleats},
        folds: 0.35,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF22283E,
      ColorChannel.bottomTrim: 0xFFE0B040,
      ColorChannel.bottomMetal: 0xFFE0B040,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stripe',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Olive and tan', {
        ColorChannel.bottom: 0xFF4E5A34,
        ColorChannel.bottomTrim: 0xFFD8C08A,
        ColorChannel.bottomMetal: 0xFFC8A040,
      }),
      Colorway('Royal and red', {
        ColorChannel.bottom: 0xFF24409A,
        ColorChannel.bottomTrim: 0xFFD8283A,
        ColorChannel.bottomMetal: 0xFFE8E8EC,
      }),
      Colorway('White and gold', {
        ColorChannel.bottom: 0xFFF4F2EC,
        ColorChannel.bottomTrim: 0xFFE0B040,
        ColorChannel.bottomMetal: 0xFFE0B040,
      }),
    ],
  ),
  LowPart(
    id: 'low_breeches_parade',
    slot: PartSlot.bottom,
    label: 'Parade breeches',
    cut: LowBottomCut(LowLegCuts.leggings, loose: false, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        waist: LowWaist.fly,
        sewn: {LowSewn.dressStripe},
        folds: 0.2,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFF4F2EC,
      ColorChannel.bottomTrim: 0xFFC8202E,
      ColorChannel.bottomMetal: 0xFFE0B040,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stripe',
      ColorChannel.bottomMetal: 'Buttons',
    },
    colorways: const [
      Colorway('Black and gold', {
        ColorChannel.bottom: 0xFF26262B,
        ColorChannel.bottomTrim: 0xFFE8B83A,
        ColorChannel.bottomMetal: 0xFFE8B83A,
      }),
      Colorway('Sky and white', {
        ColorChannel.bottom: 0xFF8AC0E8,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
        ColorChannel.bottomMetal: 0xFFE8E8EC,
      }),
      Colorway('Tan and forest', {
        ColorChannel.bottom: 0xFFD0AE78,
        ColorChannel.bottomTrim: 0xFF1E5A3C,
        ColorChannel.bottomMetal: 0xFF5A3420,
      }),
    ],
  ),
  LowPart(
    id: 'low_pyjama_plaid',
    slot: PartSlot.bottom,
    label: 'Plaid pyjama trousers',
    cut: LowBottomCut(LowLegCuts.loose, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.check,
        waist: LowWaist.drawstring,
        folds: 1,
        stack: 0.5,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF2A6A4A,
      ColorChannel.bottomTrim: 0xFF8A929C,
      ColorChannel.bottomMetal: 0xFFF0F0EA,
    },
    names: const {
      ColorChannel.bottomTrim: 'Dark bands',
      ColorChannel.bottomMetal: 'Pale bands and drawstring',
    },
    colorways: const [
      Colorway('Berry and pink', {
        ColorChannel.bottom: 0xFFC02A5A,
        ColorChannel.bottomTrim: 0xFF5A1A48,
        ColorChannel.bottomMetal: 0xFFFFD0E0,
      }),
      Colorway('Navy and sky', {
        ColorChannel.bottom: 0xFF2A3E7A,
        ColorChannel.bottomTrim: 0xFF14204A,
        ColorChannel.bottomMetal: 0xFFA8DCF8,
      }),
      Colorway('Lemon and orange', {
        ColorChannel.bottom: 0xFFFFE06A,
        ColorChannel.bottomTrim: 0xFFF0762A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
    ],
  ),
  LowPart(
    id: 'low_pyjama_satin',
    slot: PartSlot.bottom,
    label: 'Satin pyjama trousers, deep turn-ups',
    cut: LowBottomCut(LowLegCuts.deepCuff, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.satin,
        waist: LowWaist.drawstring,
        folds: 0.9,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFF6B8C8,
      ColorChannel.bottomTrim: 0xFFF49AB4,
      ColorChannel.bottomMetal: 0xFF1E6A54,
    },
    names: const {
      ColorChannel.bottomTrim: 'Turn-ups',
      ColorChannel.bottomMetal: 'Drawstring',
    },
    colorways: const [
      Colorway('Midnight and gold', {
        ColorChannel.bottom: 0xFF24285A,
        ColorChannel.bottomTrim: 0xFFF0C050,
        ColorChannel.bottomMetal: 0xFFF0C050,
      }),
      Colorway('Jade and white', {
        ColorChannel.bottom: 0xFF2AA88A,
        ColorChannel.bottomTrim: 0xFFF0FFF8,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Champagne and wine', {
        ColorChannel.bottom: 0xFFF0DCB8,
        ColorChannel.bottomTrim: 0xFF8A1E3C,
        ColorChannel.bottomMetal: 0xFF8A1E3C,
      }),
    ],
  ),
  LowPart(
    id: 'low_pyjama_clouds',
    slot: PartSlot.bottom,
    label: 'Fleece pyjama trousers, clouds',
    cut: LowBottomCut(LowLegCuts.gathered, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.clouds,
        at: 0.075,
        waist: LowWaist.drawstring,
        folds: 1,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFF8B4CC,
      ColorChannel.bottomTrim: 0xFFFFFFFF,
      ColorChannel.bottomMetal: 0xFFFFFFFF,
    },
    names: const {
      ColorChannel.bottomTrim: 'Clouds',
      ColorChannel.bottomMetal: 'Drawstring',
    },
    colorways: const [
      Colorway('Blue sky', {
        ColorChannel.bottom: 0xFF6AB8F0,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
        ColorChannel.bottomMetal: 0xFFFFF4B0,
      }),
      Colorway('Night', {
        ColorChannel.bottom: 0xFF2A2E62,
        ColorChannel.bottomTrim: 0xFFB8A8F0,
        ColorChannel.bottomMetal: 0xFFFFE27A,
      }),
      Colorway('Sunset', {
        ColorChannel.bottom: 0xFFFF9A6A,
        ColorChannel.bottomTrim: 0xFFFFE4C0,
        ColorChannel.bottomMetal: 0xFF8A2A5A,
      }),
    ],
  ),
  LowPart(
    id: 'low_pyjama_fish_trousers',
    slot: PartSlot.bottom,
    label: 'Sleep trousers, fish',
    cut: LowBottomCut(LowLegCuts.loose, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.fish,
        at: 0.082,
        waist: LowWaist.elastic,
        folds: 0.9,
        stack: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFF6F2E6,
      ColorChannel.bottomTrim: 0xFF2A6AA8,
      ColorChannel.bottomMetal: 0xFF6A8A3A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Blue fish',
      ColorChannel.bottomMetal: 'Green fish',
    },
    colorways: const [
      Colorway('Reef', {
        ColorChannel.bottom: 0xFF1E4A6A,
        ColorChannel.bottomTrim: 0xFFFF8A4A,
        ColorChannel.bottomMetal: 0xFFFFE05A,
      }),
      Colorway('Pink pond', {
        ColorChannel.bottom: 0xFFFFD4E0,
        ColorChannel.bottomTrim: 0xFFE8486A,
        ColorChannel.bottomMetal: 0xFFF0A03A,
      }),
      Colorway('Mint sea', {
        ColorChannel.bottom: 0xFFC8F4E4,
        ColorChannel.bottomTrim: 0xFF12808A,
        ColorChannel.bottomMetal: 0xFFF0604A,
      }),
    ],
  ),
  LowPart(
    id: 'low_pyjama_flower_trousers',
    slot: PartSlot.bottom,
    label: 'Flowered pyjama trousers',
    cut: LowBottomCut(LowLegCuts.loose, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.flowers,
        at: 0.078,
        waist: LowWaist.elastic,
        folds: 0.9,
        stack: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFF4F0FA,
      ColorChannel.bottomTrim: 0xFFB89AE0,
      ColorChannel.bottomMetal: 0xFFFFD45A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Flowers',
      ColorChannel.bottomMetal: 'Their middles',
    },
    colorways: const [
      Colorway('Coral garden', {
        ColorChannel.bottom: 0xFFFFF0DC,
        ColorChannel.bottomTrim: 0xFFF0604A,
        ColorChannel.bottomMetal: 0xFFFFD93A,
      }),
      Colorway('Night garden', {
        ColorChannel.bottom: 0xFF22264A,
        ColorChannel.bottomTrim: 0xFFFF8AC0,
        ColorChannel.bottomMetal: 0xFFFFE27A,
      }),
      Colorway('Blue china', {
        ColorChannel.bottom: 0xFFFFFFFF,
        ColorChannel.bottomTrim: 0xFF2A5AC8,
        ColorChannel.bottomMetal: 0xFF8AC0F4,
      }),
    ],
  ),
  LowPart(
    id: 'low_pyjama_stripe_trousers',
    slot: PartSlot.bottom,
    label: 'Striped pyjama trousers',
    cut: LowBottomCut(LowLegCuts.loose, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.pinstripes,
        at: 0.02,
        waist: LowWaist.drawstring,
        folds: 0.9,
        stack: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFC0B4CC,
      ColorChannel.bottomTrim: 0xFF8A2A4A,
      ColorChannel.bottomMetal: 0xFFFFFFFF,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stripes',
      ColorChannel.bottomMetal: 'Drawstring',
    },
    colorways: const [
      Colorway('Mint and navy', {
        ColorChannel.bottom: 0xFFC4F0DC,
        ColorChannel.bottomTrim: 0xFF22305A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Lemon and orange', {
        ColorChannel.bottom: 0xFFFFF0A8,
        ColorChannel.bottomTrim: 0xFFE8702A,
        ColorChannel.bottomMetal: 0xFFE8702A,
      }),
      Colorway('Sky and white', {
        ColorChannel.bottom: 0xFF6AA8E0,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
    ],
  ),
  LowPart(
    id: 'low_pyjama_shorts_dots',
    slot: PartSlot.bottom,
    label: 'Satin sleep shorts, dots',
    cut: LowBottomCut(LowLegCuts.looseShorts, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.spots,
        at: 0.044,
        waist: LowWaist.elastic,
        sewn: {LowSewn.band},
        folds: 1,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFF9A8C4,
      ColorChannel.bottomTrim: 0xFF1E1D22,
    },
    names: const {ColorChannel.bottomTrim: 'Dots and waistband'},
    colorways: const [
      Colorway('Lilac and white', {
        ColorChannel.bottom: 0xFFB49CE8,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
      }),
      Colorway('Black and lime', {
        ColorChannel.bottom: 0xFF26262B,
        ColorChannel.bottomTrim: 0xFFC4F03C,
      }),
      Colorway('Peach and red', {
        ColorChannel.bottom: 0xFFFFC8A0,
        ColorChannel.bottomTrim: 0xFFC8202E,
      }),
    ],
  ),
  LowPart(
    id: 'low_pyjama_shorts_doodle',
    slot: PartSlot.bottom,
    label: 'Sleep shorts, little drawings',
    cut: LowBottomCut(LowLegCuts.looseShorts, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.doodles,
        at: 0.084,
        waist: LowWaist.elastic,
        folds: 1,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFFBD4E4,
      ColorChannel.bottomTrim: 0xFFFF8AB0,
      ColorChannel.bottomMetal: 0xFFFFD93A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Pink ink',
      ColorChannel.bottomMetal: 'Yellow ink',
    },
    colorways: const [
      Colorway('On white', {
        ColorChannel.bottom: 0xFFFFFFFF,
        ColorChannel.bottomTrim: 0xFFF0604A,
        ColorChannel.bottomMetal: 0xFFFFC83A,
      }),
      Colorway('On mint', {
        ColorChannel.bottom: 0xFFC4F4E0,
        ColorChannel.bottomTrim: 0xFFFF7A5A,
        ColorChannel.bottomMetal: 0xFFFFE05A,
      }),
      Colorway('On navy', {
        ColorChannel.bottom: 0xFF24305E,
        ColorChannel.bottomTrim: 0xFFFF8AC0,
        ColorChannel.bottomMetal: 0xFFFFE27A,
      }),
    ],
  ),
  LowPart(
    id: 'low_pyjama_shorts_stripe',
    slot: PartSlot.bottom,
    label: 'Striped sleep shorts',
    cut: LowBottomCut(LowLegCuts.looseShorts, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.pinstripes,
        at: 0.017,
        waist: LowWaist.drawstring,
        folds: 1,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFFFFFFF,
      ColorChannel.bottomTrim: 0xFFF0508A,
      ColorChannel.bottomMetal: 0xFFF0508A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stripes',
      ColorChannel.bottomMetal: 'Drawstring',
    },
    colorways: const [
      Colorway('Mint and orange', {
        ColorChannel.bottom: 0xFFD8FAEC,
        ColorChannel.bottomTrim: 0xFFF0702A,
        ColorChannel.bottomMetal: 0xFFF0702A,
      }),
      Colorway('Lemon and violet', {
        ColorChannel.bottom: 0xFFFFF6B8,
        ColorChannel.bottomTrim: 0xFF7A3AC8,
        ColorChannel.bottomMetal: 0xFF7A3AC8,
      }),
      Colorway('Black and lime', {
        ColorChannel.bottom: 0xFF26262B,
        ColorChannel.bottomTrim: 0xFFB8F03C,
        ColorChannel.bottomMetal: 0xFFB8F03C,
      }),
    ],
  ),
  LowPart(
    id: 'low_pyjama_shorts_plaid',
    slot: PartSlot.bottom,
    label: 'Plaid sleep shorts',
    cut: LowBottomCut(LowLegCuts.boxers, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.check,
        waist: LowWaist.elastic,
        folds: 0.9,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF8A2A3A,
      ColorChannel.bottomTrim: 0xFF3A1A2A,
      ColorChannel.bottomMetal: 0xFFF4E4C8,
    },
    names: const {
      ColorChannel.bottomTrim: 'Dark bands',
      ColorChannel.bottomMetal: 'Pale bands',
    },
    colorways: const [
      Colorway('Sea glass', {
        ColorChannel.bottom: 0xFF6AD0C0,
        ColorChannel.bottomTrim: 0xFF1E6A7A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Violet and lemon', {
        ColorChannel.bottom: 0xFF8A5AD0,
        ColorChannel.bottomTrim: 0xFF4A2A8A,
        ColorChannel.bottomMetal: 0xFFFFF08A,
      }),
      Colorway('Tangerine', {
        ColorChannel.bottom: 0xFFFF9A4A,
        ColorChannel.bottomTrim: 0xFFC83A1E,
        ColorChannel.bottomMetal: 0xFFFFF0D0,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_quilt',
    slot: PartSlot.bottom,
    label: 'Patchwork harem trousers',
    cut: LowBottomCut(LowLegCuts.balloon, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        waist: LowWaist.drawstring,
        sewn: {LowSewn.quilt},
        folds: 1.1,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFC83A4A,
      ColorChannel.bottomTrim: 0xFFF0B03A,
      ColorChannel.bottomMetal: 0xFF2A7A8A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Second cloth',
      ColorChannel.bottomMetal: 'Third cloth, drawstring',
    },
    colorways: const [
      Colorway('Berry patch', {
        ColorChannel.bottom: 0xFF7A2A8A,
        ColorChannel.bottomTrim: 0xFFFF8AB8,
        ColorChannel.bottomMetal: 0xFF2A9A7A,
      }),
      Colorway('Orchard', {
        ColorChannel.bottom: 0xFF6A9A3A,
        ColorChannel.bottomTrim: 0xFFF8E08A,
        ColorChannel.bottomMetal: 0xFFD8502A,
      }),
      Colorway('Harbour', {
        ColorChannel.bottom: 0xFF2A4A9A,
        ColorChannel.bottomTrim: 0xFF8AD8F0,
        ColorChannel.bottomMetal: 0xFFF4F0E0,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_cutout',
    slot: PartSlot.bottom,
    label: 'Baggy jeans, huge cut-outs',
    cut: LowBottomCut(LowLegCuts.wide, rise: 0.02),
    paint: LowBottomPaint(
      const LowTrousers(sewn: {LowSewn.holes}, stitch: true, stack: 0.7),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF6E94C0,
      ColorChannel.bottomTrim: 0xFFE8C88A,
      ColorChannel.bottomMetal: 0xFFB87848,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stitching',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Black and white', {
        ColorChannel.bottom: 0xFF33343C,
        ColorChannel.bottomTrim: 0xFFF0F0F0,
        ColorChannel.bottomMetal: 0xFFD0D0D4,
      }),
      Colorway('Rose', {
        ColorChannel.bottom: 0xFFE08AA8,
        ColorChannel.bottomTrim: 0xFFFFF0D8,
        ColorChannel.bottomMetal: 0xFFF0C050,
      }),
      Colorway('Swamp and lime', {
        ColorChannel.bottom: 0xFF5A7048,
        ColorChannel.bottomTrim: 0xFFC4F03C,
        ColorChannel.bottomMetal: 0xFFE8E8E8,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_shapes',
    slot: PartSlot.bottom,
    label: 'Joggers, bright shapes',
    cut: LowBottomCut(LowLegCuts.gathered, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.print,
        waist: LowWaist.drawstring,
        folds: 0.8,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF1E1D26,
      ColorChannel.bottomTrim: 0xFFFF4A8A,
      ColorChannel.bottomMetal: 0xFF2AD0D0,
    },
    names: const {
      ColorChannel.bottomTrim: 'First shapes',
      ColorChannel.bottomMetal: 'Second shapes, drawstring',
    },
    colorways: const [
      Colorway('On white', {
        ColorChannel.bottom: 0xFFF6F6F2,
        ColorChannel.bottomTrim: 0xFFE8383A,
        ColorChannel.bottomMetal: 0xFF2A6AF0,
      }),
      Colorway('On lilac', {
        ColorChannel.bottom: 0xFFC0A8F0,
        ColorChannel.bottomTrim: 0xFFF06A2A,
        ColorChannel.bottomMetal: 0xFF1E7A6A,
      }),
      Colorway('On yellow', {
        ColorChannel.bottom: 0xFFFFE04A,
        ColorChannel.bottomTrim: 0xFFD8288A,
        ColorChannel.bottomMetal: 0xFF2A3AA8,
      }),
    ],
  ),
  LowPart(
    id: 'low_swim_swoop',
    slot: PartSlot.bottom,
    label: 'Swimming trunks, a sweeping curve',
    cut: LowBottomCut(LowLegCuts.looseShorts, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.drawstring,
        folds: 0.8,
        sewn: {LowSewn.swoop},
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF1E2A5A,
      ColorChannel.bottomTrim: 0xFFD8282E,
      ColorChannel.bottomMetal: 0xFFFFFFFF,
    },
    names: const {
      ColorChannel.bottomTrim: 'Curve',
      ColorChannel.bottomMetal: 'Piping and drawstring',
    },
    colorways: const [
      Colorway('Teal and lemon', {
        ColorChannel.bottom: 0xFF1290A0,
        ColorChannel.bottomTrim: 0xFFFFE45A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Violet and orange', {
        ColorChannel.bottom: 0xFF5A34B0,
        ColorChannel.bottomTrim: 0xFFFF8A2A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Pink and navy', {
        ColorChannel.bottom: 0xFFFF7AB0,
        ColorChannel.bottomTrim: 0xFF22305A,
        ColorChannel.bottomMetal: 0xFFFFF4DC,
      }),
    ],
  ),
  LowPart(
    id: 'low_swim_corner',
    slot: PartSlot.bottom,
    label: 'Swimming trunks, slanting corners',
    cut: LowBottomCut(LowLegCuts.boxers, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.drawstring,
        folds: 0.8,
        sewn: {LowSewn.corner},
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFFF7A2A,
      ColorChannel.bottomTrim: 0xFF22305A,
      ColorChannel.bottomMetal: 0xFFFFFFFF,
    },
    names: const {
      ColorChannel.bottomTrim: 'Corners',
      ColorChannel.bottomMetal: 'Piping and drawstring',
    },
    colorways: const [
      Colorway('Sky and red', {
        ColorChannel.bottom: 0xFF6AC0F4,
        ColorChannel.bottomTrim: 0xFFD8283A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Lime and violet', {
        ColorChannel.bottom: 0xFFB8F03C,
        ColorChannel.bottomTrim: 0xFF5A2EA8,
        ColorChannel.bottomMetal: 0xFF22202A,
      }),
      Colorway('Black and pink', {
        ColorChannel.bottom: 0xFF26262B,
        ColorChannel.bottomTrim: 0xFFFF5AA0,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
    ],
  ),
  LowPart(
    id: 'low_swim_sides',
    slot: PartSlot.bottom,
    label: 'Swimming trunks, side panels',
    cut: LowBottomCut(LowLegCuts.looseShorts, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.drawstring,
        folds: 0.8,
        sewn: {LowSewn.sideBlock},
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF2A7AE8,
      ColorChannel.bottomTrim: 0xFF6A3AB8,
      ColorChannel.bottomMetal: 0xFF8AF0E0,
    },
    names: const {
      ColorChannel.bottomTrim: 'Side panels',
      ColorChannel.bottomMetal: 'Piping and drawstring',
    },
    colorways: const [
      Colorway('Green and yellow', {
        ColorChannel.bottom: 0xFF1E8A4A,
        ColorChannel.bottomTrim: 0xFFFFDC3A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Coral and wine', {
        ColorChannel.bottom: 0xFFFF7A6A,
        ColorChannel.bottomTrim: 0xFF7A1A3C,
        ColorChannel.bottomMetal: 0xFFFFF0D8,
      }),
      Colorway('Navy and red', {
        ColorChannel.bottom: 0xFF1E2A54,
        ColorChannel.bottomTrim: 0xFFD8282E,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
    ],
  ),
  LowPart(
    id: 'low_swim_bars',
    slot: PartSlot.bottom,
    label: 'Swimming trunks, three bands',
    cut: LowBottomCut(LowLegCuts.boxers, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.drawstring,
        folds: 0.8,
        sewn: {LowSewn.bars},
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF6A34B8,
      ColorChannel.bottomTrim: 0xFFFF6A5A,
      ColorChannel.bottomMetal: 0xFF1FB8B0,
    },
    names: const {
      ColorChannel.bottomTrim: 'Middle band',
      ColorChannel.bottomMetal: 'Hem band and drawstring',
    },
    colorways: const [
      Colorway('Sunset', {
        ColorChannel.bottom: 0xFFFFC83A,
        ColorChannel.bottomTrim: 0xFFFF7A2A,
        ColorChannel.bottomMetal: 0xFFC82A5A,
      }),
      Colorway('Ice', {
        ColorChannel.bottom: 0xFF22408A,
        ColorChannel.bottomTrim: 0xFF5AB0E8,
        ColorChannel.bottomMetal: 0xFFE8F8FF,
      }),
      Colorway('Melon', {
        ColorChannel.bottom: 0xFFFF6A7A,
        ColorChannel.bottomTrim: 0xFFFFF4DC,
        ColorChannel.bottomMetal: 0xFF4AB85A,
      }),
    ],
  ),
  LowPart(
    id: 'low_swim_paper',
    slot: PartSlot.bottom,
    label: 'Swimming trunks, cut-paper shapes',
    cut: LowBottomCut(LowLegCuts.looseShorts, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.cutPaper,
        at: 0.08,
        waist: LowWaist.drawstring,
        folds: 0.8,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF6A34B8,
      ColorChannel.bottomTrim: 0xFFFF7AB0,
      ColorChannel.bottomMetal: 0xFFFF8A2A,
    },
    names: const {
      ColorChannel.bottomTrim: 'First pieces',
      ColorChannel.bottomMetal: 'Second pieces, drawstring',
    },
    colorways: const [
      Colorway('Lagoon', {
        ColorChannel.bottom: 0xFF12808A,
        ColorChannel.bottomTrim: 0xFFFFE45A,
        ColorChannel.bottomMetal: 0xFFFF7A5A,
      }),
      Colorway('Primary', {
        ColorChannel.bottom: 0xFF2A5AE8,
        ColorChannel.bottomTrim: 0xFFE8383A,
        ColorChannel.bottomMetal: 0xFFFFD93A,
      }),
      Colorway('Mint', {
        ColorChannel.bottom: 0xFFC4F4DC,
        ColorChannel.bottomTrim: 0xFFFF8AA8,
        ColorChannel.bottomMetal: 0xFF2A8A7A,
      }),
    ],
  ),
  LowPart(
    id: 'low_swim_zigzag',
    slot: PartSlot.bottom,
    label: 'Swimming trunks, zigzag bands',
    cut: LowBottomCut(LowLegCuts.boxers, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.zigzags,
        at: 0.03,
        waist: LowWaist.drawstring,
        folds: 0.7,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF26262B,
      ColorChannel.bottomTrim: 0xFFC4F03C,
      ColorChannel.bottomMetal: 0xFFFF4A9A,
    },
    names: const {
      ColorChannel.bottomTrim: 'First zigzags',
      ColorChannel.bottomMetal: 'Second zigzags, drawstring',
    },
    colorways: const [
      Colorway('Sea and sun', {
        ColorChannel.bottom: 0xFF1E3A8A,
        ColorChannel.bottomTrim: 0xFF5AE0E0,
        ColorChannel.bottomMetal: 0xFFFFD93A,
      }),
      Colorway('Coral reef', {
        ColorChannel.bottom: 0xFFFFF4E4,
        ColorChannel.bottomTrim: 0xFFFF6A5A,
        ColorChannel.bottomMetal: 0xFF1290A0,
      }),
      Colorway('Grape', {
        ColorChannel.bottom: 0xFF3A1E5A,
        ColorChannel.bottomTrim: 0xFFB07AF0,
        ColorChannel.bottomMetal: 0xFFFF9A4A,
      }),
    ],
  ),
  LowPart(
    id: 'low_swim_board',
    slot: PartSlot.bottom,
    label: 'Board shorts, a curved yoke',
    cut: LowBottomCut(LowLegCuts.boardShorts, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.drawstring,
        folds: 0.8,
        sewn: {LowSewn.swoop, LowSewn.piped},
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFD8282E,
      ColorChannel.bottomTrim: 0xFF1E2A5A,
      ColorChannel.bottomMetal: 0xFFFFFFFF,
    },
    names: const {
      ColorChannel.bottomTrim: 'Yoke and hem stripes',
      ColorChannel.bottomMetal: 'Curve and drawstring',
    },
    colorways: const [
      Colorway('Aqua and coral', {
        ColorChannel.bottom: 0xFF5AD8D8,
        ColorChannel.bottomTrim: 0xFFFF6A5A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Yellow and black', {
        ColorChannel.bottom: 0xFFFFDC3A,
        ColorChannel.bottomTrim: 0xFF26262B,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Green and cream', {
        ColorChannel.bottom: 0xFF1E7A4A,
        ColorChannel.bottomTrim: 0xFFFFF0D0,
        ColorChannel.bottomMetal: 0xFFFF8A3A,
      }),
    ],
  ),
  LowPart(
    id: 'low_swim_tropic',
    slot: PartSlot.bottom,
    label: 'Swimming trunks, big flowers',
    cut: LowBottomCut(LowLegCuts.looseShorts, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.tropic,
        at: 0.09,
        waist: LowWaist.drawstring,
        folds: 0.8,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF12606A,
      ColorChannel.bottomTrim: 0xFFFF6A8A,
      ColorChannel.bottomMetal: 0xFFFFD45A,
    },
    names: const {
      ColorChannel.bottomTrim: 'First flowers',
      ColorChannel.bottomMetal: 'Second flowers, drawstring',
    },
    colorways: const [
      Colorway('Night', {
        ColorChannel.bottom: 0xFF1E1D2A,
        ColorChannel.bottomTrim: 0xFFF0487A,
        ColorChannel.bottomMetal: 0xFFFF9A4A,
      }),
      Colorway('Sky', {
        ColorChannel.bottom: 0xFF8AD4F4,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
        ColorChannel.bottomMetal: 0xFFFFE05A,
      }),
      Colorway('Mango', {
        ColorChannel.bottom: 0xFFFF9A2A,
        ColorChannel.bottomTrim: 0xFFC82A6A,
        ColorChannel.bottomMetal: 0xFFFFF0B0,
      }),
    ],
  ),
];
