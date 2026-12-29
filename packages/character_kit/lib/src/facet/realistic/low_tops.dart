// The low-poly figures' tops, from the owner's photos: each a cut
// (`ps2_tops.dart`), what it is made of and has on it
// (`ps2_top_paint.dart`) and its colours.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

const _top = ColorChannel.top, _accent = ColorChannel.accent;
const _trim = ColorChannel.trim, _under = ColorChannel.under;

/// A top of [cut], painted as [look].
LowPart lowTop(
  String id,
  String label,
  LowTop cut,
  LowTopLook look,
  Map<String, int> own,
  Map<String, String> names,
  List<Colorway> colorways,
) => LowPart(
  id: id,
  slot: PartSlot.top,
  label: label,
  cut: LowTopCut(cut),
  paint: LowTopPaint(look),
  own: own,
  names: names,
  colorways: colorways,
);

final lowTops = <LowPart>[
  lowTop(
    'low_jersey_sports',
    'Boxy sports jersey',
    const LowTop(
      end: 0.86,
      ease: 0.034,
      box: 1,
      sleeve: 0.96,
      wide: 0.04,
      straight: true,
    ),
    const LowTopLook(
      cloth: LowTopCloth.mesh,
      print: LowTopPrint.number,
      sewn: {LowTopSewn.sporty},
      ring: _accent,
      folds: 1.2,
    ),
    const {_top: 0xFFFF8A2E, _accent: 0xFF14405E, _trim: 0xFFFFF0C8},
    const {_accent: 'Panels and number', _trim: 'Number edge, stripe'},
    const [
      Colorway('Mint and grape', {
        _top: 0xFF8FE0BE,
        _accent: 0xFF56247E,
        _trim: 0xFFFFE24A,
      }),
      Colorway('Hot pink and lime', {
        _top: 0xFFF0408C,
        _accent: 0xFF2A1A4A,
        _trim: 0xFFC4F03C,
      }),
      Colorway('Sky and brick', {
        _top: 0xFF7EC4F0,
        _accent: 0xFF9C2F22,
        _trim: 0xFFFFF4DC,
      }),
      Colorway('White and black', {
        _top: 0xFFF2F2F0,
        _accent: 0xFF1C1C20,
        _trim: 0xFFE0284A,
      }),
    ],
  ),
  // ------------------------------------------------------------ tees
  lowTop(
    'low_tee_tie_dye',
    'Tie-dye tee',
    const LowTop(ease: 0.024, box: 0.8, sleeve: 0.82, wide: 0.027, end: 0.85),
    const LowTopLook(weave: LowTopWeave.tieDye, cloth: LowTopCloth.cotton),
    const {
      _top: 0xFFFFFBEA, _accent: 0xFF7EDC5A, _trim: 0xFFFF6FA8, //
      _under: 0xFFFFD93A, ColorChannel.outer: 0xFF3AB4EA,
    },
    const {
      _top: 'Cloth',
      _accent: 'First dye',
      _trim: 'Second dye',
      _under: 'Third dye',
      ColorChannel.outer: 'Fourth dye',
    },
    const [
      Colorway('Sunburn', {
        _top: 0xFFFFF0D0,
        _accent: 0xFFE8382E,
        _trim: 0xFFFF8A1E,
        _under: 0xFF8A1E5A,
        ColorChannel.outer: 0xFFFFC83A,
      }),
      Colorway('Deep sea', {
        _top: 0xFFD8F4F0,
        _accent: 0xFF14406E,
        _trim: 0xFF1FA6A0,
        _under: 0xFF5A3AB0,
        ColorChannel.outer: 0xFF2A74D8,
      }),
      Colorway('Night bloom', {
        _top: 0xFF1E1A2E,
        _accent: 0xFFE83AA0,
        _trim: 0xFF5A3AD8,
        _under: 0xFF2AC8B0,
        ColorChannel.outer: 0xFFF07A2A,
      }),
      Colorway('Orchard', {
        _top: 0xFFFFF6DC,
        _accent: 0xFF5A8A2A,
        _trim: 0xFFD8443A,
        _under: 0xFFF0B42A,
        ColorChannel.outer: 0xFF8A4A2A,
      }),
    ],
  ),
  lowTop(
    'low_tee_star',
    'Big star tee over a white one',
    const LowTop(ease: 0.024, box: 0.8, sleeve: 0.8, wide: 0.026, tail: true),
    const LowTopLook(print: LowTopPrint.star),
    const {
      _top: 0xFF26262B,
      _accent: 0xFF3F74B8,
      _trim: 0xFF8FB4DC,
      _under: 0xFFEDEDEF,
    },
    const {_accent: 'Star', _trim: 'Star edge', _under: 'Tee under it'},
    const [
      Colorway('Tangerine and teal', {
        _top: 0xFFF07A28,
        _accent: 0xFF0F6E74,
        _trim: 0xFFF8E7C0,
        _under: 0xFFF8E7C0,
      }),
      Colorway('Lilac and lemon', {
        _top: 0xFFB19BDD,
        _accent: 0xFFF3E04A,
        _trim: 0xFF4A2A7A,
        _under: 0xFFFFFFFF,
      }),
    ],
  ),
  lowTop(
    'low_tee_sunset',
    'Oversized sunset tee, long sleeves under',
    const LowTop(
      ease: 0.026,
      box: 0.85,
      sleeve: 0.84,
      wide: 0.028,
      longUnder: true,
    ),
    const LowTopLook(print: LowTopPrint.sunset),
    const {
      _top: 0xFFA92A2E,
      _accent: 0xFFF6C23C,
      _trim: 0xFFEE7A2A,
      _under: 0xFFE8E6E0,
    },
    const {_accent: 'Sun', _trim: 'Sea', _under: 'Long sleeves'},
    const [
      Colorway('Night drive', {
        _top: 0xFF2A2458,
        _accent: 0xFFFF6FA8,
        _trim: 0xFF35C7D4,
        _under: 0xFF8E86C8,
      }),
      Colorway('Mint and cherry', {
        _top: 0xFF9ADBC1,
        _accent: 0xFFD8264A,
        _trim: 0xFF1E5C6A,
        _under: 0xFFD8264A,
      }),
    ],
  ),
  lowTop(
    'low_tee_comet',
    'Comet tee',
    const LowTop(ease: 0.019, box: 0.7, sleeve: 0.7, wide: 0.021),
    const LowTopLook(print: LowTopPrint.comet),
    const {_top: 0xFF2B2A2C, _accent: 0xFFC8372E, _trim: 0xFFE9E2D2},
    const {_accent: 'Comet', _trim: 'Its core and stars'},
    const [
      Colorway('Lime and violet', {
        _top: 0xFF4B2C86,
        _accent: 0xFFB4E03A,
        _trim: 0xFFFFFFFF,
      }),
      Colorway('Sand and sea', {
        _top: 0xFFE9D6A8,
        _accent: 0xFF1F7F9C,
        _trim: 0xFFE8542E,
      }),
    ],
  ),
  lowTop(
    'low_tee_ball',
    'Ball club tee',
    const LowTop(ease: 0.025, box: 0.9, sleeve: 0.86, wide: 0.029),
    const LowTopLook(print: LowTopPrint.ball, cloth: LowTopCloth.fleece),
    const {_top: 0xFF6C7278, _accent: 0xFF33363C, _trim: 0xFF33363C},
    const {_accent: 'Ball', _trim: 'Bars'},
    const [
      Colorway('Court', {
        _top: 0xFF1D6F5A,
        _accent: 0xFFF39A2E,
        _trim: 0xFFF3EAD2,
      }),
      Colorway('Bubblegum', {
        _top: 0xFFF39CC0,
        _accent: 0xFF2F3FA0,
        _trim: 0xFFFFFFFF,
      }),
    ],
  ),
  lowTop(
    'low_tee_waves',
    'Zigzag tee over striped sleeves',
    const LowTop(
      ease: 0.02,
      box: 0.75,
      sleeve: 0.72,
      wide: 0.022,
      longUnder: true,
      tail: true,
    ),
    const LowTopLook(print: LowTopPrint.waves),
    const {
      _top: 0xFF61458C,
      _accent: 0xFFF2F0F6,
      _trim: 0xFFD9D9E4,
      _under: 0xFF23222C,
    },
    const {_accent: 'Zigzag', _trim: 'Sleeve stripes', _under: 'Long sleeves'},
    const [
      Colorway('Sherbet', {
        _top: 0xFFFFB25C,
        _accent: 0xFFFFFFFF,
        _trim: 0xFFFFFFFF,
        _under: 0xFFE8407A,
      }),
      Colorway('Pond', {
        _top: 0xFF2E7D5B,
        _accent: 0xFFE8F06A,
        _trim: 0xFFE8F06A,
        _under: 0xFF153A4A,
      }),
    ],
  ),
  lowTop(
    'low_polo_layered',
    'Striped polo over long sleeves',
    const LowTop(
      neck: LowNeck.collar,
      ease: 0.024,
      box: 0.8,
      sleeve: 0.8,
      wide: 0.026,
      longUnder: true,
    ),
    const LowTopLook(
      weave: LowTopWeave.stripes,
      at: 0.026,
      sewn: {LowTopSewn.placket},
    ),
    const {_top: 0xFF2F8FD0, _accent: 0xFFD8ECF6, _under: 0xFFF0F0F0},
    const {_accent: 'Stripes and collar', _under: 'Long sleeves, buttons'},
    const [
      Colorway('Clay and mint', {
        _top: 0xFFB8522F,
        _accent: 0xFFBFE8D0,
        _under: 0xFFF6EBD8,
      }),
      Colorway('Grape soda', {
        _top: 0xFF6A35A0,
        _accent: 0xFFF7A8D0,
        _under: 0xFF2A1840,
      }),
    ],
  ),
  lowTop(
    'low_tee_mock',
    'Mock-neck tee, tucked in',
    const LowTop(
      neck: LowNeck.mock,
      hem: LowTopHem.tucked,
      ease: 0.02,
      sleeve: 0.72,
      wide: 0.026,
    ),
    const LowTopLook(),
    const {_top: 0xFFF08CB4},
    const {},
    const [
      Colorway('Midnight', {_top: 0xFF2B2744}),
      Colorway('Pistachio', {_top: 0xFFB4D88A}),
      Colorway('Paprika', {_top: 0xFFD6482A}),
    ],
  ),
  lowTop(
    'low_tee_scoop',
    'Scoop-neck tee, tucked in',
    const LowTop(
      neck: LowNeck.open,
      hem: LowTopHem.tucked,
      ease: 0.006,
      box: 0.1,
      sleeve: 0.42,
      wide: 0.007,
    ),
    const LowTopLook(line: LowTopLine.scoop, folds: 0.5),
    const {_top: 0xFFD8412C},
    const {},
    const [
      Colorway('Marigold', {_top: 0xFFF2AE2A}),
      Colorway('Lagoon', {_top: 0xFF1E8E94}),
      Colorway('Cream', {_top: 0xFFF3E9D2}),
    ],
  ),
  lowTop(
    'low_tee_skulls',
    'V-neck tee, little skulls',
    const LowTop(
      neck: LowNeck.open,
      end: 0.75,
      ease: 0.007,
      box: 0.15,
      sleeve: 0.45,
      wide: 0.009,
    ),
    const LowTopLook(
      line: LowTopLine.vee,
      weave: LowTopWeave.skulls,
      sewn: {LowTopSewn.checkHem},
      folds: 0.5,
    ),
    const {_top: 0xFF1F1F24, _accent: 0xFFC9CCD2, _trim: 0xFFEDEDED},
    const {_accent: 'Skulls and neck', _trim: 'Checked hem'},
    const [
      Colorway('Hot pink', {
        _top: 0xFF201A24,
        _accent: 0xFFFF4F9A,
        _trim: 0xFFFF4F9A,
      }),
      Colorway('Sky and navy', {
        _top: 0xFF9CD3EE,
        _accent: 0xFF23356E,
        _trim: 0xFF23356E,
      }),
    ],
  ),
  // ------------------------------------------------------------ crops
  lowTop(
    'low_crop_boxy',
    'Loose crop tee',
    const LowTop(end: -1.12, ease: 0.013, box: 0.05, sleeve: 0.72, wide: 0.027),
    const LowTopLook(folds: 1.5),
    const {_top: 0xFF232327},
    const {},
    const [
      Colorway('Acid', {_top: 0xFFC6E23C}),
      Colorway('Coral', {_top: 0xFFF4735C}),
      Colorway('Ice', {_top: 0xFFCFE6F0}),
    ],
  ),
  lowTop(
    'low_crop_shiny',
    'Shiny crop tee',
    const LowTop(end: -1.15, ease: 0.006, box: 0.15, sleeve: 0.5, wide: 0.006),
    const LowTopLook(cloth: LowTopCloth.shiny, folds: 0.7),
    const {_top: 0xFF6A6C74},
    const {},
    const [
      Colorway('Copper', {_top: 0xFFC4683A}),
      Colorway('Beetle', {_top: 0xFF1F8A6E}),
      Colorway('Violet', {_top: 0xFF7A48C8}),
    ],
  ),
  lowTop(
    'low_crop_net',
    'Badge crop, net sleeves',
    const LowTop(
      end: -1.2,
      ease: 0.018,
      box: 0.7,
      sleeve: 2,
      wide: 0.01,
      cuffed: true,
    ),
    const LowTopLook(
      print: LowTopPrint.badge,
      sewn: {LowTopSewn.sheerSleeves},
      cloth: LowTopCloth.fleece,
    ),
    const {_top: 0xFF26282E, _accent: 0xFF9FA8B4, _trim: 0xFFE6E8EC},
    const {_accent: 'Badge', _trim: 'Badge edge'},
    const [
      Colorway('Plum and gold', {
        _top: 0xFF5A2450,
        _accent: 0xFFE8B23A,
        _trim: 0xFFFBEFCB,
      }),
      Colorway('Forest and pink', {
        _top: 0xFF1F4A38,
        _accent: 0xFFF48CB6,
        _trim: 0xFFFFFFFF,
      }),
    ],
  ),
  lowTop(
    'low_crop_frill',
    'Off-shoulder frill crop',
    const LowTop(
      neck: LowNeck.open,
      end: -1.45,
      ease: 0.007,
      box: 0.2,
      sleeve: 0.52,
      wide: 0.016,
    ),
    const LowTopLook(
      line: LowTopLine.shoulders,
      sewn: {LowTopSewn.frills},
      folds: 0.4,
      cloth: LowTopCloth.cotton,
    ),
    const {_top: 0xFFEFE6F0},
    const {},
    const [
      Colorway('Sunflower', {_top: 0xFFF6C638}),
      Colorway('Sea green', {_top: 0xFF4FB79C}),
      Colorway('Cherry', {_top: 0xFFC8283C}),
    ],
  ),
  // ------------------------------------------------------------ long sleeves
  lowTop(
    'low_long_wide_stripe',
    'Wide-striped long sleeve',
    const LowTop(ease: 0.021, box: 0.75, sleeve: 2, wide: 0.02, end: 0.8),
    const LowTopLook(weave: LowTopWeave.wide, at: 0.12),
    const {_top: 0xFFDCC8A8, _accent: 0xFF2C3148},
    const {_accent: 'Stripes'},
    const [
      Colorway('Orange and brown', {_top: 0xFFF08C32, _accent: 0xFF5A2E1E}),
      Colorway('Pink and green', {_top: 0xFFF6B4C8, _accent: 0xFF1F6A48}),
      Colorway('Sky and red', {_top: 0xFFA6D4EC, _accent: 0xFFC42C34}),
    ],
  ),
  lowTop(
    'low_knit_crew',
    'Fine knit over a white tee',
    const LowTop(
      ease: 0.011,
      box: 0.4,
      sleeve: 2,
      wide: 0.011,
      end: 0.45,
      cuffed: true,
      tail: true,
    ),
    const LowTopLook(folds: 0.7, cloth: LowTopCloth.fleece),
    const {_top: 0xFF202126, _under: 0xFFF1F1F1},
    const {_under: 'Tee under it'},
    const [
      Colorway('Moss', {_top: 0xFF6C7A36, _under: 0xFFF6EFD8}),
      Colorway('Magenta', {_top: 0xFFB82A78, _under: 0xFFFBD8E8}),
      Colorway('Butter', {_top: 0xFFF2D98A, _under: 0xFFFFFFFF}),
    ],
  ),
  lowTop(
    'low_long_roll',
    'Fitted roll-neck',
    const LowTop(
      neck: LowNeck.roll,
      end: 0.1,
      ease: 0.005,
      box: 0.08,
      sleeve: 2,
      wide: 0.0055,
    ),
    const LowTopLook(folds: 0.45),
    const {_top: 0xFF1E1F24},
    const {},
    const [
      Colorway('Rust', {_top: 0xFFA94A22}),
      Colorway('Teal', {_top: 0xFF13666E}),
      Colorway('Oat', {_top: 0xFFE4D6BC}),
    ],
  ),
  lowTop(
    'low_long_lines',
    'Ribbed jumper, thin lines',
    const LowTop(ease: 0.013, box: 0.45, sleeve: 2, wide: 0.013, end: 0.55),
    const LowTopLook(
      cloth: LowTopCloth.ribbed,
      weave: LowTopWeave.lines,
      at: 0.075,
      folds: 0.6,
    ),
    const {_top: 0xFFB4CC3C, _accent: 0xFFB0302C, _trim: 0xFFF2D85A},
    const {_accent: 'First line', _trim: 'Second line'},
    const [
      Colorway('Lavender', {
        _top: 0xFFB8A4E0,
        _accent: 0xFF3A2A80,
        _trim: 0xFFFFF0A0,
      }),
      Colorway('Tomato', {
        _top: 0xFFDC4A34,
        _accent: 0xFFFFE2B8,
        _trim: 0xFF1F5A6A,
      }),
    ],
  ),
  lowTop(
    'low_long_bands',
    'Ribbed jumper, warm bands',
    const LowTop(ease: 0.01, box: 0.35, sleeve: 2, wide: 0.011, end: 0.35),
    const LowTopLook(
      cloth: LowTopCloth.ribbed,
      weave: LowTopWeave.bands,
      at: 0.21,
      folds: 0.6,
    ),
    const {
      _top: 0xFF4A3158,
      _accent: 0xFFD79A2E,
      _trim: 0xFF7A2E2C,
      _under: 0xFF3E5A6E,
    },
    const {_accent: 'Second band', _trim: 'Third band', _under: 'Fourth band'},
    const [
      Colorway('Ice cream', {
        _top: 0xFFF8D8C0,
        _accent: 0xFFF08CA8,
        _trim: 0xFF8FD0C0,
        _under: 0xFF7A4A34,
      }),
      Colorway('Aurora', {
        _top: 0xFF17324E,
        _accent: 0xFF3CC8A0,
        _trim: 0xFF8A5AD0,
        _under: 0xFFE8F0B0,
      }),
    ],
  ),
  lowTop(
    'low_polo_long',
    'Long-sleeved striped polo',
    const LowTop(
      neck: LowNeck.collar,
      hem: LowTopHem.gathered,
      end: -0.2,
      ease: 0.018,
      sleeve: 2,
      wide: 0.017,
    ),
    const LowTopLook(
      weave: LowTopWeave.stripes,
      at: 0.017,
      sewn: {LowTopSewn.placket},
    ),
    const {_top: 0xFFE6E2DC, _accent: 0xFF8D8A90, _under: 0xFFF6F4EE},
    const {_accent: 'Stripes and collar', _under: 'Buttons'},
    const [
      Colorway('Peach and wine', {
        _top: 0xFFFBC8A4,
        _accent: 0xFF7A1F3A,
        _under: 0xFFFFFFFF,
      }),
      Colorway('Aqua and navy', {
        _top: 0xFF8ADCD8,
        _accent: 0xFF1E2C60,
        _under: 0xFFFFFFFF,
      }),
    ],
  ),
  lowTop(
    'low_crop_long_stripe',
    'Loose striped long-sleeve crop',
    const LowTop(end: -1.02, ease: 0.0125, box: 0.05, sleeve: 2, wide: 0.021),
    const LowTopLook(weave: LowTopWeave.wide, at: 0.034, folds: 1.5),
    const {_top: 0xFFB9D8E2, _accent: 0xFF1F2A44},
    const {_accent: 'Stripes'},
    const [
      Colorway('Lemon and plum', {_top: 0xFFF6E87A, _accent: 0xFF5C2A5C}),
      Colorway('Red and pink', {_top: 0xFFF7B0C4, _accent: 0xFFC4202E}),
    ],
  ),
  lowTop(
    'low_sweat_crop',
    'Cropped sweatshirt, badge',
    const LowTop(
      hem: LowTopHem.gathered,
      end: -0.8,
      ease: 0.026,
      box: 0.75,
      sleeve: 2,
      wide: 0.027,
      cuffed: true,
    ),
    const LowTopLook(print: LowTopPrint.badge, cloth: LowTopCloth.fleece),
    const {_top: 0xFF2C5A40, _accent: 0xFFF0C23A, _trim: 0xFFF5F2E6},
    const {_accent: 'Badge', _trim: 'Badge edge'},
    const [
      Colorway('Orchid and lime', {
        _top: 0xFFC27AD0,
        _accent: 0xFF9ADB2E,
        _trim: 0xFF2E1A44,
      }),
      Colorway('Cobalt and coral', {
        _top: 0xFF2A4EB0,
        _accent: 0xFFFF7A5C,
        _trim: 0xFFFFFFFF,
      }),
    ],
  ),
  lowTop(
    'low_knit_shoulders',
    'Chunky off-shoulder crop knit',
    const LowTop(
      neck: LowNeck.open,
      hem: LowTopHem.gathered,
      end: -1.15,
      ease: 0.018,
      sleeve: 2,
      wide: 0.021,
      cuffed: true,
    ),
    const LowTopLook(
      cloth: LowTopCloth.chunky,
      line: LowTopLine.shoulders,
      folds: 0.7,
    ),
    const {_top: 0xFF8A5638},
    const {},
    const [
      Colorway('Moss', {_top: 0xFF7E8F3C}),
      Colorway('Powder blue', {_top: 0xFF9CC2E0}),
      Colorway('Raspberry', {_top: 0xFFB82E5C}),
    ],
  ),
  // ------------------------------------------------------------ shirts
  lowTop(
    'low_shirt_leaves',
    'Leaf shirt',
    const LowTop(
      neck: LowNeck.collar,
      end: 0.85,
      ease: 0.024,
      box: 0.85,
      sleeve: 0.76,
      wide: 0.028,
    ),
    const LowTopLook(
      cloth: LowTopCloth.cotton,
      weave: LowTopWeave.leaves,
      sewn: {LowTopSewn.buttons, LowTopSewn.pocket},
    ),
    const {
      _top: 0xFF9AD4A4,
      _accent: 0xFF86C894,
      _trim: 0xFFB6E2B8,
      _under: 0xFFF4F4EC,
    },
    const {
      _accent: 'Collar, dark leaves',
      _trim: 'Pale leaves',
      _under: 'Buttons',
    },
    const [
      Colorway('Sunset palms', {
        _top: 0xFFF2843C,
        _accent: 0xFF8A2A5C,
        _trim: 0xFFF9C84A,
        _under: 0xFFFFF4D8,
      }),
      Colorway('Midnight garden', {
        _top: 0xFF1C2444,
        _accent: 0xFF2E8A7C,
        _trim: 0xFFE8749C,
        _under: 0xFFF0E8D0,
      }),
    ],
  ),
  lowTop(
    'low_tee_bib',
    'Frilled bib top over a tee',
    const LowTop(
      hem: LowTopHem.open,
      end: 0.1,
      ease: 0.013,
      box: 0.4,
      sleeve: 0.62,
      wide: 0.022,
    ),
    const LowTopLook(
      cloth: LowTopCloth.cotton,
      sewn: {LowTopSewn.bib, LowTopSewn.rolled},
    ),
    const {_top: 0xFFDC2A28, _under: 0xFFF2F0EC},
    const {_under: 'Bib top'},
    const [
      Colorway('Turquoise and peach', {_top: 0xFF1FA6A8, _under: 0xFFFCD2B0}),
      Colorway('Black and lilac', {_top: 0xFF26222E, _under: 0xFFC9B4EA}),
    ],
  ),
];
