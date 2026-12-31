// The low-poly figures' tops without sleeves, and the corsets, from the
// owner's photos: as `low_tops.dart`'s, cut away and strapped by
// `ps2_strap_paint.dart`.
import '../parts.dart';
import 'low_parts.dart';
import 'low_tops.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

const _top = ColorChannel.top, _accent = ColorChannel.accent;
const _trim = ColorChannel.trim, _under = ColorChannel.under;

final lowStrapTops = <LowPart>[
  lowTop(
    'low_halter_vee',
    'Halter top, tucked in',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      hem: LowTopHem.tucked,
      ease: 0.005,
      box: 0.1,
    ),
    const LowTopLook(line: LowTopLine.halter, folds: 0.5),
    const {_top: 0xFFD23A2A},
    const {},
    const [
      Colorway('Tangerine', {_top: 0xFFF28A2C}),
      Colorway('Peacock', {_top: 0xFF0F7F86}),
      Colorway('Plum', {_top: 0xFF6A2A5E}),
    ],
  ),
  lowTop(
    'low_cami_bound',
    'Long cami, dark edge',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -0.2,
      ease: 0.004,
      box: 0.08,
    ),
    const LowTopLook(
      line: LowTopLine.cami,
      bound: 0.006,
      sewn: {LowTopSewn.ruched},
      folds: 0.4,
    ),
    const {_top: 0xFF5FD6E0, _trim: 0xFF2C2440},
    const {_trim: 'Edge and straps'},
    const [
      Colorway('Lemon and orange', {_top: 0xFFF6E45A, _trim: 0xFFE8622A}),
      Colorway('Rose and wine', {_top: 0xFFF39CB4, _trim: 0xFF6E1834}),
      Colorway('Fern and cream', {_top: 0xFF4F8A4A, _trim: 0xFFF6EED2}),
    ],
  ),
  lowTop(
    'low_cami_plain',
    'Plain cami, tucked in',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      hem: LowTopHem.tucked,
      ease: 0.004,
      box: 0.08,
    ),
    const LowTopLook(line: LowTopLine.cami, folds: 0.45),
    const {_top: 0xFF1E1E22},
    const {},
    const [
      Colorway('Pistachio', {_top: 0xFFB8DC8E}),
      Colorway('Coral', {_top: 0xFFF2705A}),
      Colorway('Iris', {_top: 0xFF6A5AC8}),
    ],
  ),
  lowTop(
    'low_vest_crop',
    'Sleeveless high-neck crop',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -0.75,
      ease: 0.005,
      box: 0.1,
    ),
    const LowTopLook(line: LowTopLine.high, folds: 0.5),
    const {_top: 0xFFF0EEE8},
    const {},
    const [
      Colorway('Apricot', {_top: 0xFFF8B27A}),
      Colorway('Bottle green', {_top: 0xFF1F5A46}),
      Colorway('Periwinkle', {_top: 0xFF8C9CE8}),
    ],
  ),
  lowTop(
    'low_tank_ribbed',
    'Ribbed high-neck tank',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -0.12,
      ease: 0.004,
      box: 0.08,
    ),
    const LowTopLook(
      line: LowTopLine.high,
      cloth: LowTopCloth.ribbed,
      folds: 0.4,
    ),
    const {_top: 0xFFECEDEF},
    const {},
    const [
      Colorway('Cherry cola', {_top: 0xFF7A1E2C}),
      Colorway('Aqua', {_top: 0xFF6FD0CC}),
      Colorway('Mustard', {_top: 0xFFD8A02A}),
    ],
  ),
  lowTop(
    'low_crop_bralet',
    'Heart-neck strappy crop',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -1.42,
      ease: 0.005,
      box: 0.1,
    ),
    const LowTopLook(line: LowTopLine.heart, folds: 0.5),
    const {_top: 0xFFF2F1EE},
    const {},
    const [
      Colorway('Mango', {_top: 0xFFF7A83A}),
      Colorway('Cobalt', {_top: 0xFF2C52C8}),
      Colorway('Raspberry', {_top: 0xFFC42A62}),
    ],
  ),
  lowTop(
    'low_leotard',
    'Gym leotard',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      hem: LowTopHem.tucked,
      ease: 0.003,
      box: 0.05,
      suit: true,
    ),
    const LowTopLook(line: LowTopLine.tank, folds: 0.3),
    const {_top: 0xFF9A3CE0},
    const {},
    const [
      Colorway('Neon coral', {_top: 0xFFFF5A5A}),
      Colorway('Electric teal', {_top: 0xFF12B8B0}),
      Colorway('Sunshine', {_top: 0xFFF8D22E}),
    ],
  ),
  lowTop(
    'low_vest_fringe',
    'Tied vest, long fringe',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: 0.5,
      ease: 0.0045,
      box: 0.12,
    ),
    const LowTopLook(
      line: LowTopLine.vest,
      sewn: {LowTopSewn.knot, LowTopSewn.fringe},
      folds: 0.6,
    ),
    const {_top: 0xFF1F1D20},
    const {},
    const [
      Colorway('Tobacco suede', {_top: 0xFFA8682E}),
      Colorway('Turquoise', {_top: 0xFF1FA3A3}),
      Colorway('Brick', {_top: 0xFFB0402A}),
    ],
  ),
  lowTop(
    'low_halter_charms',
    'Halter crop, star charms',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -1.12,
      ease: 0.005,
      box: 0.1,
    ),
    const LowTopLook(
      line: LowTopLine.halter,
      sewn: {LowTopSewn.charms},
      folds: 0.5,
    ),
    const {_top: 0xFF1D1D21, _trim: 0xFFC9CED8},
    const {_trim: 'Stars'},
    const [
      Colorway('Grape and gold', {_top: 0xFF5A2C86, _trim: 0xFFF2C84A}),
      Colorway('Tomato and white', {_top: 0xFFD8402E, _trim: 0xFFFFF6E4}),
    ],
  ),
  lowTop(
    'low_tie_shiny',
    'Shiny tie-front halter',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -1.42,
      ease: 0.005,
      box: 0.1,
    ),
    const LowTopLook(
      line: LowTopLine.tieFront,
      sewn: {LowTopSewn.knot},
      cloth: LowTopCloth.shiny,
      folds: 0.6,
    ),
    const {_top: 0xFF1690B8},
    const {},
    const [
      Colorway('Hot pink', {_top: 0xFFE83A8C}),
      Colorway('Gold', {_top: 0xFFD8A83A}),
      Colorway('Lime', {_top: 0xFF8CC832}),
    ],
  ),
  lowTop(
    'low_tie_flashes',
    'Racing halter, tied',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -1.25,
      ease: 0.005,
      box: 0.1,
    ),
    const LowTopLook(
      line: LowTopLine.tieFront,
      sewn: {LowTopSewn.bow},
      weave: LowTopWeave.flashes,
      bound: 0.007,
      folds: 0.4,
    ),
    const {_top: 0xFFF2D21E, _accent: 0xFF1C1C20, _trim: 0xFF1C1C20},
    const {_accent: 'Flashes', _trim: 'Edge and bow'},
    const [
      Colorway('Orange and navy', {
        _top: 0xFFF27A24,
        _accent: 0xFF1E2A5A,
        _trim: 0xFFF6EEDC,
      }),
      Colorway('Mint and berry', {
        _top: 0xFF8CE0C0,
        _accent: 0xFF8A1E56,
        _trim: 0xFF8A1E56,
      }),
    ],
  ),
  lowTop(
    'low_halter_face',
    'Round halter, winking face',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -1.45,
      ease: 0.004,
      box: 0.1,
    ),
    const LowTopLook(
      line: LowTopLine.disc,
      print: LowTopPrint.face,
      bound: 0.005,
      folds: 0.2,
    ),
    const {
      _top: 0xFFFFFFFF, _accent: 0xFF1C1C24, _trim: 0xFFF04A8A, //
    },
    const {_accent: 'Face', _trim: 'Edge, band and tongue'},
    const [
      Colorway('Lime and violet', {
        _top: 0xFFB8EC3A,
        _accent: 0xFF4A1F86,
        _trim: 0xFFF2742A,
      }),
      Colorway('Peach and teal', {
        _top: 0xFFFFB48A,
        _accent: 0xFF0F5F66,
        _trim: 0xFFE23A3A,
      }),
      Colorway('Midnight', {
        _top: 0xFF22204A,
        _accent: 0xFFFFE04A,
        _trim: 0xFF4AE0D0,
      }),
    ],
  ),
  lowTop(
    'low_strings_dots',
    'Dotted triangle top',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -1.45,
      ease: 0.003,
      box: 0.08,
    ),
    const LowTopLook(
      line: LowTopLine.strings,
      sewn: {LowTopSewn.bow},
      weave: LowTopWeave.dots,
      at: 0.03,
      folds: 0.3,
    ),
    const {_top: 0xFF1E1C20, _accent: 0xFFF4F0E8, _trim: 0xFF1E1C20},
    const {_accent: 'Dots', _trim: 'Bow'},
    const [
      Colorway('Cherry and pink', {
        _top: 0xFFC8283A,
        _accent: 0xFFFBC8D4,
        _trim: 0xFFFBC8D4,
      }),
      Colorway('Sea and lemon', {
        _top: 0xFF1F7F9C,
        _accent: 0xFFF8E86A,
        _trim: 0xFFF8E86A,
      }),
    ],
  ),
  lowTop(
    'low_strings_camo',
    'Camo triangle top, striped edge',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -1.45,
      ease: 0.003,
      box: 0.08,
    ),
    const LowTopLook(
      line: LowTopLine.strings,
      sewn: {LowTopSewn.stripedEdge},
      weave: LowTopWeave.camo,
      bound: 0.0085,
      folds: 0.3,
    ),
    const {
      _top: 0xFF7C8464,
      _accent: 0xFF4C5A3C,
      _trim: 0xFFF2C4D4,
      _under: 0xFF2A2430,
    },
    const {
      _accent: 'Dark patches',
      _trim: 'Pale patches and edge',
      _under: 'Edge stripes',
    },
    const [
      Colorway('Blue camo', {
        _top: 0xFF6E9CC8,
        _accent: 0xFF2E4E86,
        _trim: 0xFFDCECF8,
        _under: 0xFFE8502E,
      }),
      Colorway('Sunset camo', {
        _top: 0xFFF0905A,
        _accent: 0xFFA83A5A,
        _trim: 0xFFFBD88A,
        _under: 0xFF4A1E4A,
      }),
    ],
  ),
  lowTop(
    'low_bustier_fringe',
    'Strapless bustier, fringed',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -0.5,
      ease: 0.005,
      box: 0.08,
    ),
    const LowTopLook(
      line: LowTopLine.strapless,
      sewn: {LowTopSewn.bones, LowTopSewn.fringeTop},
      cloth: LowTopCloth.cotton,
      folds: 0.3,
    ),
    const {_top: 0xFF222126, _trim: 0xFF8A8C96},
    const {_trim: 'Laces behind'},
    const [
      Colorway('Cognac', {_top: 0xFF9C5426, _trim: 0xFFF0D8A8}),
      Colorway('Emerald', {_top: 0xFF136A50, _trim: 0xFFE8C860}),
      Colorway('Lilac', {_top: 0xFFB49AE0, _trim: 0xFF4A2C7A}),
    ],
  ),
  lowTop(
    'low_corset_busk',
    'Strappy corset, metal studs',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -0.35,
      ease: 0.004,
      box: 0.05,
    ),
    const LowTopLook(
      line: LowTopLine.sweetheart,
      sewn: {LowTopSewn.bones, LowTopSewn.busk},
      cloth: LowTopCloth.cotton,
      folds: 0.3,
    ),
    const {_top: 0xFF1F1F26, _trim: 0xFFC2C6D0},
    const {_trim: 'Studs and laces'},
    const [
      Colorway('Oxblood and gold', {_top: 0xFF6E1626, _trim: 0xFFE8BE58}),
      Colorway('Powder blue', {_top: 0xFFA4C8EC, _trim: 0xFFF4F4F8}),
      Colorway('Moss and copper', {_top: 0xFF5A6A34, _trim: 0xFFD88A4A}),
    ],
  ),
  lowTop(
    'low_corset_laced',
    'Laced corset over a long top',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 2,
      end: -0.15,
      ease: 0.005,
      box: 0.08,
      wide: 0.0055,
    ),
    const LowTopLook(
      line: LowTopLine.scoop,
      sewn: {LowTopSewn.corset, LowTopSewn.laces},
      folds: 0.5,
    ),
    const {_top: 0xFF232228, _accent: 0xFF19181C, _trim: 0xFFB4B8C4},
    const {_top: 'Long top', _accent: 'Corset', _trim: 'Laces and eyelets'},
    const [
      Colorway('White and scarlet', {
        _top: 0xFFF2EEE6,
        _accent: 0xFFB81E30,
        _trim: 0xFFF6E8C8,
      }),
      Colorway('Lavender and ink', {
        _top: 0xFFC4B0EC,
        _accent: 0xFF2A2050,
        _trim: 0xFFF4D86A,
      }),
      Colorway('Moss and rust', {
        _top: 0xFF8A9A5A,
        _accent: 0xFF8A3A1E,
        _trim: 0xFFF0E0B8,
      }),
    ],
  ),
  lowTop(
    'low_halter_butterfly',
    'Butterfly halter',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -1.3,
      ease: 0.004,
      box: 0.05,
    ),
    const LowTopLook(
      line: LowTopLine.butterfly,
      cloth: LowTopCloth.denim,
      folds: 0.2,
    ),
    const {ColorChannel.top: 0xFF6E9AC8, ColorChannel.accent: 0xFFC4DAF0},
    const {ColorChannel.accent: 'Edges and veins'},
    const [
      Colorway('Monarch', {
        ColorChannel.top: 0xFFFF8A1E,
        ColorChannel.accent: 0xFF1E1C20,
      }),
      Colorway('Violet and mint', {
        ColorChannel.top: 0xFF7A4CC8,
        ColorChannel.accent: 0xFFB8F0D8,
      }),
      Colorway('Pink and cherry', {
        ColorChannel.top: 0xFFFFA8CC,
        ColorChannel.accent: 0xFFB01E40,
      }),
    ],
  ),
];
