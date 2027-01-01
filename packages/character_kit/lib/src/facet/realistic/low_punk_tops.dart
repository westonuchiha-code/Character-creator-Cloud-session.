// The low-poly figures' punk, goth and club tops, from the owner's photos:
// `low_tops.dart`'s cuts with `ps2_punk_paint.dart`'s studs, patches, nets
// and prints (every one our own).
import '../parts.dart';
import 'low_parts.dart';
import 'low_tops.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

const _top = ColorChannel.top, _accent = ColorChannel.accent;
const _trim = ColorChannel.trim, _under = ColorChannel.under;
const _outer = ColorChannel.outer;

const _wide = <double>[
  -0.45, 0.078, -0.2, 0.06, 0, 0.05, 0.12, 0.046, 0.2, 0.05, //
];

// Open wide enough to see what is under it.
const _vest = <double>[
  -0.45, 0.092, -0.2, 0.08, 0, 0.066, 0.12, 0.052, 0.2, 0.052, //
];

final lowPunkTops = <LowPart>[
  lowTop(
    'low_jacket_studded',
    'Leather jacket, studs all over, piped edges',
    const LowTop(
      neck: LowNeck.collar,
      end: 0.2,
      ease: 0.024,
      box: 0.8,
      sleeve: 2,
      wide: 0.024,
      gap: _wide,
    ),
    const LowTopLook(
      cloth: LowTopCloth.leather,
      ring: _top,
      sewn: {LowTopSewn.zip, LowTopSewn.lapels},
      trims: {LowTopTrim.studs, LowTopTrim.whiteEdge, LowTopTrim.slantZips},
      over: LowInner(neck: 0.1),
    ),
    const {
      _top: 0xFF1B1A1F, _accent: 0xFFEDE8DC, _trim: 0xFFD6DAE0, //
      _under: 0xFFF2F0EA,
    },
    const {_accent: 'Piping', _trim: 'Studs', _under: 'Top under it'},
    const [
      Colorway('Hot pink and gold', {
        _top: 0xFFD81E78, _accent: 0xFF1B1A1F, _trim: 0xFFF0C24A, //
        _under: 0xFF1B1A1F,
      }),
      Colorway('Bottle green', {
        _top: 0xFF12402E, _accent: 0xFFB8F03C, _trim: 0xFFD6DAE0, //
        _under: 0xFF6A1F9A,
      }),
      Colorway('White and black', {
        _top: 0xFFF0EEE8, _accent: 0xFF1B1A1F, _trim: 0xFF50545E, //
        _under: 0xFFE8323C,
      }),
    ],
  ),
  lowTop(
    'low_jacket_leopard_lapels',
    'Leather jacket, leopard lapels, patches',
    const LowTop(
      neck: LowNeck.collar,
      end: 0.05,
      ease: 0.021,
      box: 0.7,
      sleeve: 2,
      wide: 0.021,
      gap: _wide,
    ),
    const LowTopLook(
      cloth: LowTopCloth.leather,
      ring: _top,
      sewn: {LowTopSewn.zip, LowTopSewn.lapels},
      trims: {
        LowTopTrim.leopardLapels,
        LowTopTrim.patches,
        LowTopTrim.slantZips,
      },
      over: LowInner(print: LowTopPrint.thorns),
    ),
    const {
      _top: 0xFFA81E2C, _accent: 0xFFD8A050, _trim: 0xFFF2E8D0, //
      _under: 0xFF1D1C21, _outer: 0xFF6FB83C,
    },
    const {
      _accent: 'Leopard and patches',
      _trim: 'Patches and print',
      _under: 'Tee under it',
      _outer: 'The back patch',
    },
    const [
      Colorway('Black and pink', {
        _top: 0xFF1D1C21, _accent: 0xFFFF6AAE, _trim: 0xFFF2F0EA, //
        _under: 0xFF3A1E5A, _outer: 0xFF4AD0C0,
      }),
      Colorway('Violet and snow', {
        _top: 0xFF4E2A8A, _accent: 0xFFE4E0EA, _trim: 0xFFF0D040, //
        _under: 0xFF1D1C21, _outer: 0xFFF0803A,
      }),
      Colorway('Teal and orange', {
        _top: 0xFF0F6470, _accent: 0xFFF08A2E, _trim: 0xFFFFF0D8, //
        _under: 0xFFF2ECE0, _outer: 0xFFC03A9A,
      }),
    ],
  ),
  lowTop(
    'low_vest_patches',
    'Denim vest, patches and pins, over a tee',
    const LowTop(
      neck: LowNeck.collar,
      end: 0.05,
      ease: 0.021,
      box: 0.8,
      sleeve: 0.66,
      wide: 0.02,
      gap: _vest,
    ),
    const LowTopLook(
      cloth: LowTopCloth.denim,
      ring: _top,
      sleeves: _under,
      sewn: {LowTopSewn.lapels},
      trims: {LowTopTrim.patches, LowTopTrim.frayed},
      over: LowInner(neck: 0.118, print: LowTopPrint.bonfire),
    ),
    const {
      _top: 0xFF2C3444, _accent: 0xFFF0782A, _trim: 0xFFF6D84A, //
      _under: 0xFF1C1B20, _outer: 0xFF6FB83C,
    },
    const {
      _accent: 'Patches and flames',
      _trim: 'Pins and hot flames',
      _under: 'Tee under it',
      _outer: 'The thing in the fire',
    },
    const [
      Colorway('Sky and candy', {
        _top: 0xFF7AA6D8, _accent: 0xFFFF5A9A, _trim: 0xFFFFE66A, //
        _under: 0xFFF6F2EA, _outer: 0xFF5A3AA8,
      }),
      Colorway('Rust and mint', {
        _top: 0xFF9A4A22, _accent: 0xFF2AB890, _trim: 0xFFC8F6D0, //
        _under: 0xFF26303A, _outer: 0xFFF2F0EA,
      }),
      Colorway('Bleached and violet', {
        _top: 0xFFD8DCE4, _accent: 0xFF8A3AD0, _trim: 0xFF6AE8F0, //
        _under: 0xFF1C1B20, _outer: 0xFFF04A5A,
      }),
    ],
  ),
  lowTop(
    'low_vest_studded_crop',
    'Cropped vest, studded all over',
    const LowTop(
      neck: LowNeck.open,
      end: -0.85,
      ease: 0.012,
      box: 0.3,
      sleeve: 0,
      gap: _vest,
    ),
    const LowTopLook(
      cloth: LowTopCloth.leather,
      line: LowTopLine.waistcoat,
      trims: {LowTopTrim.studAll, LowTopTrim.frayed},
      over: LowInner(neck: 0.045, round: 1.4, end: LowInnerEnd.chest),
    ),
    const {_top: 0xFF1D1C21, _trim: 0xFFD6DAE0, _under: 0xFF26252B},
    const {_trim: 'Studs', _under: 'Crop top under it'},
    const [
      Colorway('Red and brass', {
        _top: 0xFF9A1622, _trim: 0xFFE8B84A, _under: 0xFF1D1C21, //
      }),
      Colorway('White and steel', {
        _top: 0xFFEDEAE4, _trim: 0xFF5A5E68, _under: 0xFFF04A9A, //
      }),
      Colorway('Purple and silver', {
        _top: 0xFF4A1F7A, _trim: 0xFFDDE2EA, _under: 0xFFB8F03C, //
      }),
    ],
  ),
  lowTop(
    'low_vest_frayed_straps',
    'Torn denim vest over a strappy crop',
    const LowTop(
      neck: LowNeck.open,
      end: -0.55,
      ease: 0.015,
      box: 0.6,
      sleeve: 0,
      gap: _vest,
    ),
    const LowTopLook(
      cloth: LowTopCloth.denim,
      line: LowTopLine.waistcoat,
      trims: {LowTopTrim.patches, LowTopTrim.frayed, LowTopTrim.netHem},
      over: LowInner(neck: 0.06, round: 1.6, end: LowInnerEnd.chest),
    ),
    const {
      _top: 0xFF24232A, _accent: 0xFFC82434, _trim: 0xFFE8E4DA, //
      _under: 0xFF141317, _outer: 0xFFE8E4DA,
    },
    const {
      _accent: 'Patches and flames',
      _trim: 'Pins and hot flames',
      _under: 'Crop top under it',
      _outer: 'The back patch',
    },
    const [
      Colorway('Acid blue', {
        _top: 0xFF4A86C8, _accent: 0xFFF0E03A, _trim: 0xFFFFFFFF, //
        _under: 0xFFE8327A, _outer: 0xFF1D1C21,
      }),
      Colorway('Moss and coral', {
        _top: 0xFF5A6A34, _accent: 0xFFFF7A5A, _trim: 0xFFFFE8C0, //
        _under: 0xFF26221C, _outer: 0xFFE8D8B0,
      }),
      Colorway('Pink wash', {
        _top: 0xFFF0A0C0, _accent: 0xFF3A2A8A, _trim: 0xFF8AF0E0, //
        _under: 0xFF3A2A8A, _outer: 0xFFFFF4F8,
      }),
    ],
  ),
  lowTop(
    'low_tee_thorns',
    'Tee, a name in thorns',
    const LowTop(ease: 0.02, box: 0.75, sleeve: 0.75, wide: 0.024),
    const LowTopLook(print: LowTopPrint.thorns),
    const {_top: 0xFF1B1B20, _accent: 0xFFF2ECE6, _trim: 0xFFC82434},
    const {_accent: 'Print', _trim: 'Print edge'},
    const [
      Colorway('Blood', {
        _top: 0xFF7A1420, _accent: 0xFF120E12, _trim: 0xFFF08A8A, //
      }),
      Colorway('Slime', {
        _top: 0xFF2A2438, _accent: 0xFFA8F03C, _trim: 0xFF2A8A4A, //
      }),
      Colorway('Ice', {
        _top: 0xFFE8F0F6, _accent: 0xFF2A4AB8, _trim: 0xFF8AD0F0, //
      }),
    ],
  ),
  lowTop(
    'low_tee_bonfire',
    'Tee, a horned thing in a bonfire',
    const LowTop(ease: 0.018, box: 0.7, sleeve: 0.7, wide: 0.022),
    const LowTopLook(print: LowTopPrint.bonfire),
    const {
      _top: 0xFF1C1B20, _accent: 0xFFF0641E, _trim: 0xFFFFD84A, //
      _outer: 0xFF6A3A9A,
    },
    const {
      _accent: 'Flames',
      _trim: 'Hot flames and eyes',
      _outer: 'The thing',
    },
    const [
      Colorway('Blue fire', {
        _top: 0xFF20243A, _accent: 0xFF2A6AE8, _trim: 0xFFA8F0FF, //
        _outer: 0xFFF2F0EA,
      }),
      Colorway('Green fire on cream', {
        _top: 0xFFF2E8D4, _accent: 0xFF2A9A4A, _trim: 0xFFD8F05A, //
        _outer: 0xFF26202A,
      }),
      Colorway('Pink fire on maroon', {
        _top: 0xFF5A1430, _accent: 0xFFFF5AA8, _trim: 0xFFFFD0E0, //
        _outer: 0xFF1C1218,
      }),
    ],
  ),
  lowTop(
    'low_tee_drips',
    'Long tee, a dripping round sign',
    const LowTop(end: 1, ease: 0.024, box: 0.85, sleeve: 0.75, wide: 0.026),
    const LowTopLook(print: LowTopPrint.drips, folds: 1.2),
    const {_top: 0xFF1A1A1E, _accent: 0xFFF4F2EC, _trim: 0xFF1A1A1E},
    const {_accent: 'Paint', _trim: 'Dark half'},
    const [
      Colorway('Orange on teal', {
        _top: 0xFF0F5A62, _accent: 0xFFFF9A3A, _trim: 0xFF0A2A30, //
      }),
      Colorway('Lime on violet', {
        _top: 0xFF4A2A8A, _accent: 0xFFC0F040, _trim: 0xFF1E1040, //
      }),
      Colorway('Red on bone', {
        _top: 0xFFEEE6D4, _accent: 0xFFC8202E, _trim: 0xFF2A2226, //
      }),
    ],
  ),
  lowTop(
    'low_tee_torn_net',
    'Slashed tee over a fishnet top',
    const LowTop(
      neck: LowNeck.open,
      end: 0.3,
      ease: 0.012,
      box: 0.4,
      sleeve: 2,
      wide: 0.009,
    ),
    const LowTopLook(
      line: LowTopLine.scoop,
      print: LowTopPrint.thorns,
      trims: {LowTopTrim.netUnder},
      folds: 0.8,
    ),
    const {
      _top: 0xFF26242A, _accent: 0xFFF0642A, _trim: 0xFFF2E8D0, //
      _under: 0xFF121115,
    },
    const {_accent: 'Print', _trim: 'Print edge', _under: 'Fishnet'},
    const [
      Colorway('White and pink net', {
        _top: 0xFFF0EEE8, _accent: 0xFF1D1C21, _trim: 0xFFFF5AA0, //
        _under: 0xFFFF3A90,
      }),
      Colorway('Green and black', {
        _top: 0xFF3A8A3E, _accent: 0xFF16161A, _trim: 0xFFE8F05A, //
        _under: 0xFF16161A,
      }),
      Colorway('Red and violet net', {
        _top: 0xFFB81E2A, _accent: 0xFFFFE8D0, _trim: 0xFF1D1C21, //
        _under: 0xFF6A2AB8,
      }),
    ],
  ),
  lowTop(
    'low_crop_fangs',
    'Spattered crop tee, bared teeth on the back',
    const LowTop(end: -0.9, ease: 0.02, box: 0.5, sleeve: 0.72, wide: 0.032),
    const LowTopLook(
      weave: LowTopWeave.splatter,
      at: 0.09,
      trims: {LowTopTrim.fangsBack},
    ),
    const {
      _top: 0xFFEDE4D4, _accent: 0xFFC8242E, _trim: 0xFF1FA088, //
      _under: 0xFFE0A84A,
    },
    const {
      _accent: 'Mouth, cord, first paint',
      _trim: 'Tassel, second paint',
      _under: 'Third paint',
    },
    const [
      Colorway('Ink and gold', {
        _top: 0xFF22222A, _accent: 0xFFE8A82E, _trim: 0xFFF2F0EA, //
        _under: 0xFFC8242E,
      }),
      Colorway('Sky and cherry', {
        _top: 0xFFA8D4F0, _accent: 0xFFE0305A, _trim: 0xFFF8E04A, //
        _under: 0xFFFFFFFF,
      }),
      Colorway('Lilac and lime', {
        _top: 0xFFC8B0F0, _accent: 0xFF5A1E9A, _trim: 0xFFA8E82E, //
        _under: 0xFFFF8AC0,
      }),
    ],
  ),
  lowTop(
    'low_tee_shoulder_layer',
    'Tee off the shoulders, long sleeves under it',
    const LowTop(
      neck: LowNeck.open,
      end: 0.55,
      ease: 0.022,
      box: 0.7,
      sleeve: 0.95,
      wide: 0.03,
      longUnder: true,
    ),
    const LowTopLook(
      line: LowTopLine.shoulders,
      print: LowTopPrint.bonfire,
      folds: 1.2,
    ),
    const {
      _top: 0xFF2A282E, _accent: 0xFF9A1C24, _trim: 0xFFE8D8C0, //
      _under: 0xFFA8A8AC, _outer: 0xFFC8C4C0,
    },
    const {
      _accent: 'Flames',
      _trim: 'Hot flames and eyes',
      _under: 'Long sleeves',
      _outer: 'The thing',
    },
    const [
      Colorway('Rose and black', {
        _top: 0xFFE88AA0, _accent: 0xFF7A1E4A, _trim: 0xFFFFF0E0, //
        _under: 0xFF1E1C22, _outer: 0xFF1E1C22,
      }),
      Colorway('Forest and rust', {
        _top: 0xFF22483A, _accent: 0xFFE8702A, _trim: 0xFFF8D870, //
        _under: 0xFF9A3E1E, _outer: 0xFFF2E8D0,
      }),
      Colorway('Denim blue and lemon', {
        _top: 0xFF3A5A9A, _accent: 0xFFF05A8A, _trim: 0xFFFFF07A, //
        _under: 0xFFF6E46A, _outer: 0xFF1A2244,
      }),
    ],
  ),
  lowTop(
    'low_bomber_clear',
    'See-through bomber, colours turning in the light',
    const LowTop(
      neck: LowNeck.mock,
      hem: LowTopHem.gathered,
      end: -0.1,
      ease: 0.036,
      box: 0.9,
      sleeve: 2,
      wide: 0.042,
      cuffed: true,
      gap: _wide,
    ),
    const LowTopLook(
      beneath: LowBeneath(
        LowTop(neck: LowNeck.open, sleeve: 0, end: -1.0, ease: 0.005, box: 0.1),
        LowTopLook(
          cloth: LowTopCloth.ribbed,
          line: LowTopLine.tank,
          folds: 0.4,
        ),
      ),
      cloth: LowTopCloth.shiny,
      ring: _top,
      sewn: {LowTopSewn.zip},
      over: LowInner(neck: 0.052, round: 1.4, end: LowInnerEnd.chest),
      trims: {LowTopTrim.clear, LowTopTrim.pearl},
      folds: 1.3,
    ),
    const {
      _top: 0xFFB8A8F0, _accent: 0xFF8AE0E8, _trim: 0xFFF8A8D8, //
      _under: 0xFF17161B,
    },
    const {
      _top: 'Film',
      _accent: 'Film, turned to the light',
      _trim: 'Film, turned away',
      _under: 'Crop top under it',
    },
    const [
      Colorway('Petrol', {
        _top: 0xFF2A6A8A, _accent: 0xFF6A3AA8, _trim: 0xFF3AC890, //
        _under: 0xFFF0F0EC,
      }),
      Colorway('Peach fizz', {
        _top: 0xFFFFC8A0, _accent: 0xFFFFF0A0, _trim: 0xFFFF9AB0, //
        _under: 0xFFE8304A,
      }),
      Colorway('Lime soda', {
        _top: 0xFFC8F07A, _accent: 0xFF8AF0D8, _trim: 0xFFF8F8A8, //
        _under: 0xFF3A2A7A,
      }),
    ],
  ),
  lowTop(
    'low_jacket_field_big',
    'Huge field jacket over a hoodie',
    const LowTop(
      neck: LowNeck.collar,
      hood: true,
      hem: LowTopHem.gathered,
      end: 0.2,
      ease: 0.05,
      box: 1,
      sleeve: 2,
      wide: 0.062,
      cuffed: true,
      gap: _wide,
    ),
    const LowTopLook(
      cloth: LowTopCloth.cotton,
      ring: _under,
      collar: _top,
      sewn: {LowTopSewn.zip, LowTopSewn.flaps},
      trims: {LowTopTrim.hipPockets},
      over: LowInner(neck: 0.17, cords: true),
      folds: 1.4,
    ),
    const {_top: 0xFF6A5E54, _under: 0xFF2E2D33, _trim: 0xFFC8CCD2},
    const {_under: 'Hoodie under it', _trim: 'Press studs'},
    const [
      Colorway('Olive and orange', {
        _top: 0xFF5C6636, _under: 0xFFF07A2A, _trim: 0xFFE0B84A, //
      }),
      Colorway('Ice blue and berry', {
        _top: 0xFFA8C8DC, _under: 0xFF8A1E5A, _trim: 0xFFF2F2F0, //
      }),
      Colorway('Brick and mint', {
        _top: 0xFF9A3A2A, _under: 0xFFA8E8C8, _trim: 0xFF2A2A2E, //
      }),
    ],
  ),
  lowTop(
    'low_parka_check',
    'Hooded parka to the hips over a checked shirt',
    const LowTop(
      neck: LowNeck.mock,
      hood: true,
      end: 0.85,
      ease: 0.034,
      box: 0.9,
      sleeve: 2,
      wide: 0.032,
      gap: _wide,
    ),
    const LowTopLook(
      cloth: LowTopCloth.cotton,
      ring: _top,
      sewn: {LowTopSewn.zip},
      trims: {LowTopTrim.hipPockets, LowTopTrim.drawnWaist},
      over: LowInner(neck: 0.13, weave: LowTopWeave.plaid, at: 0.05),
    ),
    const {_top: 0xFF77805E, _under: 0xFF23232A, _outer: 0xFFF0EEE8},
    const {_under: 'Shirt under it', _outer: 'Its checks'},
    const [
      Colorway('Mustard and plum', {
        _top: 0xFFD09A2A, _under: 0xFF4A1E4A, _outer: 0xFFF0A8C0, //
      }),
      Colorway('Navy and red', {
        _top: 0xFF22305A, _under: 0xFFB82230, _outer: 0xFF1A1A1E, //
      }),
      Colorway('Lilac and green', {
        _top: 0xFFB0A0D0, _under: 0xFF1E5A3A, _outer: 0xFFF2F0D8, //
      }),
    ],
  ),
  lowTop(
    'low_jacket_checker',
    'Short chequered jacket',
    const LowTop(
      neck: LowNeck.mock,
      end: -0.8,
      ease: 0.026,
      box: 0.6,
      sleeve: 2,
      wide: 0.028,
      gap: _wide,
    ),
    const LowTopLook(
      cloth: LowTopCloth.cotton,
      weave: LowTopWeave.checker,
      at: 0.024,
      ring: _accent,
      sewn: {LowTopSewn.zip},
      over: LowInner(neck: 0.05, round: 1.4, end: LowInnerEnd.chest),
    ),
    const {_top: 0xFFF0EEEA, _accent: 0xFF1B1B20, _under: 0xFF1B1B20},
    const {_accent: 'Dark squares', _under: 'Crop top under it'},
    const [
      Colorway('Pink and black', {
        _top: 0xFFFF6AB0, _accent: 0xFF1B1B20, _under: 0xFFB8F03C, //
      }),
      Colorway('Red and cream', {
        _top: 0xFFF6EAD0, _accent: 0xFFC82430, _under: 0xFFF6EAD0, //
      }),
      Colorway('Sky and navy', {
        _top: 0xFF8AD0F0, _accent: 0xFF1E2A66, _under: 0xFFF8E04A, //
      }),
    ],
  ),
  lowTop(
    'low_halter_mail',
    'Halter top of chain mail',
    const LowTop(
      neck: LowNeck.open,
      sleeve: 0,
      end: -1.0,
      ease: 0.006,
      box: 0.1,
    ),
    const LowTopLook(
      line: LowTopLine.halter,
      weave: LowTopWeave.mail,
      at: 0.0125,
      cloth: LowTopCloth.cotton,
      folds: 0.4,
      bound: 0.005,
    ),
    const {_top: 0xFFC8CCD4, _trim: 0xFFE8ECF2},
    const {_top: 'Rings', _trim: 'Edge'},
    const [
      Colorway('Gold', {_top: 0xFFE8B63E, _trim: 0xFFFFE08A}),
      Colorway('Black steel', {_top: 0xFF5A5E6A, _trim: 0xFF2A2C34}),
      Colorway('Copper', {_top: 0xFFD87A4A, _trim: 0xFF8AE0C8}),
    ],
  ),
  lowTop(
    'low_shirt_buffalo',
    'Big-checked shirt, laced shirt and long sleeves under it',
    const LowTop(
      neck: LowNeck.collar,
      end: 0.95,
      ease: 0.024,
      box: 0.85,
      sleeve: 0.95,
      wide: 0.026,
      longUnder: true,
      gap: _wide,
    ),
    const LowTopLook(
      weave: LowTopWeave.gingham,
      at: 0.042,
      cloth: LowTopCloth.cotton,
      ring: _top,
      sewn: {LowTopSewn.buttons, LowTopSewn.pocket},
      over: LowInner(neck: 0.125, laced: true),
    ),
    const {
      _top: 0xFFE09A22, _accent: 0xFF1E1C20, _trim: 0xFF6A5A48, //
      _under: 0xFFE4D2B0,
    },
    const {
      _accent: 'Dark checks',
      _trim: 'Lace and buttons',
      _under: 'Shirt under it',
    },
    const [
      Colorway('Red and black', {
        _top: 0xFFC82A2A, _accent: 0xFF1E1C20, _trim: 0xFFF0E8D8, //
        _under: 0xFF5A5450,
      }),
      Colorway('Turquoise and brown', {
        _top: 0xFF3AB8B0, _accent: 0xFF4A2A1A, _trim: 0xFF4A2A1A, //
        _under: 0xFFF6E8C8,
      }),
      Colorway('Pink and violet', {
        _top: 0xFFFFA0C4, _accent: 0xFF5A2A8A, _trim: 0xFF2A1A44, //
        _under: 0xFFF2F0F6,
      }),
    ],
  ),
  lowTop(
    'low_jumper_fluffy_crop',
    'Fluffy cropped jumper',
    const LowTop(end: -1.05, ease: 0.016, box: 0.35, sleeve: 1.92, wide: 0.02),
    const LowTopLook(cloth: LowTopCloth.fur, ring: _top, folds: 0.5),
    const {_top: 0xFF6E9ADC},
    const {},
    const [
      Colorway('Tangerine', {_top: 0xFFFF8A3A}),
      Colorway('Orchid', {_top: 0xFFD070D8}),
      Colorway('Lime', {_top: 0xFFB8E04A}),
    ],
  ),
  lowTop(
    'low_cardigan_checker',
    'Baggy cardigan over a chequered tee',
    const LowTop(
      neck: LowNeck.mock,
      end: 0.8,
      ease: 0.036,
      box: 0.95,
      sleeve: 2,
      wide: 0.036,
      cuffed: true,
      gap: _vest,
    ),
    const LowTopLook(
      cloth: LowTopCloth.chunky,
      ring: _top,
      sewn: {LowTopSewn.buttons},
      over: LowInner(neck: 0.125, weave: LowTopWeave.checker, at: 0.034),
      folds: 1.2,
    ),
    const {
      _top: 0xFF6A6460, _trim: 0xFF2A2624, _under: 0xFFD8B8B4, //
      _outer: 0xFF7A3A40,
    },
    const {
      _trim: 'Buttons',
      _under: 'Tee under it',
      _outer: 'Its dark squares',
    },
    const [
      Colorway('Moss and lemon', {
        _top: 0xFF6A7A3A, _trim: 0xFFE8D8A8, _under: 0xFFFFF0A0, //
        _outer: 0xFF2A6A7A,
      }),
      Colorway('Plum and sky', {
        _top: 0xFF5A2A4E, _trim: 0xFFF0C04A, _under: 0xFFC8E8F8, //
        _outer: 0xFF3A6AB8,
      }),
      Colorway('Cream and tomato', {
        _top: 0xFFF0E4CC, _trim: 0xFF8A5A3A, _under: 0xFFF2F0EA, //
        _outer: 0xFFD8402E,
      }),
    ],
  ),
];
