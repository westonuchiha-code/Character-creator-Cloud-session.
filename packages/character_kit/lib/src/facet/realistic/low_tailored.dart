// Dressed up, and not: a blazer, a tie, braces, a turban, a hooded vest,
// for people who had none of these to wear.
import '../parts.dart';
import 'low_hats.dart' show lowHat;
import 'low_parts.dart';
import 'low_tops.dart' show lowTop;
import 'ps2_paint.dart';
import 'low_skirt.dart';
import 'ps2_shape.dart';

const _top = ColorChannel.top, _accent = ColorChannel.accent;
const _trim = ColorChannel.trim, _under = ColorChannel.under;
const _outer = ColorChannel.outer;
const _silk = ColorChannel.necklace, _mark = ColorChannel.pendant;
const _bottom = ColorChannel.bottom, _line = ColorChannel.bottomTrim;
const _web = ColorChannel.belt, _hide = ColorChannel.belt2;
const _metal = ColorChannel.beltMetal;
const _hat = ColorChannel.hat, _hat2 = ColorChannel.hatAccent;

// Shut by a button under the chest (a height over it, half the width there).
const _lapelled = <double>[-0.055, 0, -0.05, 0, 0.12, 0.05, 0.2, 0.056];

// Hanging open, well apart.
const _thrown = <double>[-0.3, 0.085, 0, 0.066, 0.12, 0.058, 0.2, 0.054];

LowPart _tie(
  String id,
  String label,
  LowTieStuff stuff,
  Map<String, int> own,
  Map<String, String> names,
  List<Colorway> ways, {
  bool bow = false,
}) => LowPart(
  id: id,
  slot: PartSlot.neck,
  label: label,
  cut: LowTieCut(bow: bow),
  paint: LowTiePaint(stuff),
  own: own,
  names: names,
  colorways: ways,
);

final lowTailored = <LowPart>[
  lowTop(
    'low_jacket_blazer',
    'Blazer over a shirt, bound edges',
    const LowTop(
      neck: LowNeck.collar,
      end: 0.86,
      straight: true,
      ease: 0.019,
      box: 0.72,
      sleeve: 2,
      wide: 0.021,
      gap: _lapelled,
    ),
    const LowTopLook(
      cloth: LowTopCloth.cotton,
      ring: _top,
      sewn: {LowTopSewn.tailored},
      trims: {LowTopTrim.blazer},
      over: LowInner(neck: 0.15, collar: true),
    ),
    const {
      _top: 0xFF1E3A6E,
      _accent: 0xFFF2C14A,
      _trim: 0xFFE0B040,
      _under: 0xFFF6F4EE,
    },
    const {_accent: 'Bound edges', _trim: 'Buttons', _under: 'Shirt'},
    const [
      Colorway('Plum and mint', {
        _top: 0xFF5A1E54,
        _accent: 0xFFA8F0D4,
        _trim: 0xFFD3D7DD,
        _under: 0xFFFFE6F0,
      }),
      Colorway('Rust and sky', {
        _top: 0xFFB0482A,
        _accent: 0xFF9AD8F4,
        _trim: 0xFF4A2A20,
        _under: 0xFFDDF0FA,
      }),
      Colorway('Bottle green and coral', {
        _top: 0xFF12503C,
        _accent: 0xFFFF8A6A,
        _trim: 0xFFE0B040,
        _under: 0xFFFFF3D0,
      }),
    ],
  ),
  _tie(
    'low_neck_tie',
    'Tie',
    LowTieStuff.plain,
    const {_silk: 0xFFC8202E},
    const {_silk: 'Tie'},
    const [
      Colorway('Turquoise', {_silk: 0xFF18A8A8}),
      Colorway('Mustard', {_silk: 0xFFE0A52A}),
      Colorway('Ink', {_silk: 0xFF22264A}),
    ],
  ),
  _tie(
    'low_neck_tie_striped',
    'Striped tie',
    LowTieStuff.stripes,
    const {_silk: 0xFF2A2F66, _mark: 0xFFF2C14A},
    const {_silk: 'Tie', _mark: 'Stripes'},
    const [
      Colorway('Cherry and ice', {_silk: 0xFFB01E34, _mark: 0xFFCDEBF8}),
      Colorway('Lime and violet', {_silk: 0xFF6A3AC0, _mark: 0xFFC4F04A}),
      Colorway('Forest and pink', {_silk: 0xFF1F5A3C, _mark: 0xFFFF9EC0}),
    ],
  ),
  _tie(
    'low_neck_tie_dots',
    'Spotted tie',
    LowTieStuff.dots,
    const {_silk: 0xFFF08A3C, _mark: 0xFFFFF6E4},
    const {_silk: 'Tie', _mark: 'Spots'},
    const [
      Colorway('Teal and coral', {_silk: 0xFF0F6A74, _mark: 0xFFFF8E78}),
      Colorway('Black and lemon', {_silk: 0xFF1C1B20, _mark: 0xFFFFE24A}),
      Colorway('Lilac and plum', {_silk: 0xFFC4A8F0, _mark: 0xFF4E2468}),
    ],
  ),
  for (final (id, label, striped, own, ways) in const [
    (
      'low_waist_braces',
      'Braces',
      false,
      {_web: 0xFFC8202E, _hide: 0xFF4A2A1C, _metal: 0xFFD3D7DD},
      [
        Colorway('Mustard', {
          _web: 0xFFE0A52A,
          _hide: 0xFF2A1A14,
          _metal: 0xFFE6B740,
        }),
        Colorway('Black and tan', {
          _web: 0xFF1D1B1F,
          _hide: 0xFFB8783C,
          _metal: 0xFFD3D7DD,
        }),
        Colorway('Aqua', {
          _web: 0xFF3CD0C4,
          _hide: 0xFF5A1E54,
          _metal: 0xFFE6B740,
        }),
      ],
    ),
    (
      'low_waist_braces_striped',
      'Striped braces',
      true,
      {_web: 0xFF22305A, _hide: 0xFFF2EAD8, _metal: 0xFFE6B740},
      [
        Colorway('Lime and violet', {
          _web: 0xFF6A3AC0,
          _hide: 0xFFC4F04A,
          _metal: 0xFFD3D7DD,
        }),
        Colorway('Forest and orange', {
          _web: 0xFF1F5A3C,
          _hide: 0xFFF08A3C,
          _metal: 0xFFE6B740,
        }),
        Colorway('Pink and red', {
          _web: 0xFFFFB0CC,
          _hide: 0xFFC8202E,
          _metal: 0xFFD3D7DD,
        }),
      ],
    ),
  ])
    LowPart(
      id: id,
      slot: PartSlot.waist,
      label: label,
      cut: const LowBracesCut(),
      paint: LowBracesPaint(striped: striped),
      own: own,
      names: {
        _web: 'Straps',
        _hide: striped ? 'Leather and stripe' : 'Leather',
        _metal: 'Clips',
      },
      colorways: ways,
    ),
  lowHat(
    'low_hat_turban',
    'Turban',
    const LowHat(
      line: [0, 0.78, 45, 0.72, 90, 0.54, 135, 0.42, 180, 0.38],
      rows: [(0, 0.014), (0.3, 0.032), (0.7, 0.038), (1, 0.034)],
      peak: 1.2,
      square: 2.3,
      lean: 0.008,
    ),
    const LowHatLook(LowHatStuff.wound),
    const {_hat: 0xFFE8862A, _hat2: 0xFF7A1E3C},
    const {_hat: 'Cloth', _hat2: 'Cloth under it'},
    const [
      Colorway('Royal and gold', {_hat: 0xFF2A44B0, _hat2: 0xFFF2C14A}),
      Colorway('Rose and teal', {_hat: 0xFFE87A9E, _hat2: 0xFF0F6A74}),
      Colorway('Ivory and crimson', {_hat: 0xFFF4EEDC, _hat2: 0xFFB01E34}),
      Colorway('Emerald and lemon', {_hat: 0xFF0F7A54, _hat2: 0xFFFFE66A}),
    ],
  ),
  lowTop(
    'low_hoodie_sleeveless',
    'Sleeveless hoodie',
    const LowTop(
      neck: LowNeck.mock,
      hem: LowTopHem.gathered,
      hood: true,
      end: 0.1,
      ease: 0.018,
      box: 0.6,
      sleeve: 0,
    ),
    const LowTopLook(
      cloth: LowTopCloth.fleece,
      ring: _accent,
      trims: {LowTopTrim.pouch, LowTopTrim.cords},
    ),
    const {_top: 0xFF6A3AC0, _accent: 0xFFC4F04A, _outer: 0xFFF6F4EE},
    const {_accent: 'Hood’s lining', _outer: 'Cords'},
    const [
      Colorway('Tangerine and navy', {
        _top: 0xFFF0782A,
        _accent: 0xFF1E2A5A,
        _outer: 0xFFFFF0DC,
      }),
      Colorway('Ash and hot pink', {
        _top: 0xFF8A8F99,
        _accent: 0xFFFF4A96,
        _outer: 0xFFFF4A96,
      }),
      Colorway('Pine and butter', {
        _top: 0xFF1F5A48,
        _accent: 0xFFFFE08A,
        _outer: 0xFFFFE08A,
      }),
    ],
  ),
  _tie(
    'low_neck_bow_tie',
    'Bow tie',
    LowTieStuff.plain,
    const {_silk: 0xFF8A1E3C},
    const {_silk: 'Bow tie'},
    const [
      Colorway('Peacock', {_silk: 0xFF0F8A96}),
      Colorway('Marigold', {_silk: 0xFFF2A92A}),
      Colorway('Ink', {_silk: 0xFF1E1D26}),
    ],
    bow: true,
  ),
  _tie(
    'low_neck_bow_tie_dots',
    'Spotted bow tie',
    LowTieStuff.dots,
    const {_silk: 0xFF2A44B0, _mark: 0xFFFFF0C8},
    const {_silk: 'Bow tie', _mark: 'Spots'},
    const [
      Colorway('Tomato and sky', {_silk: 0xFFD8402C, _mark: 0xFFBCE8FA}),
      Colorway('Pistachio and plum', {_silk: 0xFFB4D88A, _mark: 0xFF5A1E54}),
      Colorway('Black and hot pink', {_silk: 0xFF1E1D26, _mark: 0xFFFF5A9E}),
    ],
    bow: true,
  ),
  lowTop(
    'low_jacket_suit_bare',
    'Open suit jacket, nothing under it',
    const LowTop(
      neck: LowNeck.collar,
      end: 0.86,
      straight: true,
      ease: 0.022,
      box: 0.8,
      sleeve: 2,
      wide: 0.022,
      gap: _thrown,
    ),
    const LowTopLook(
      cloth: LowTopCloth.cotton,
      ring: _top,
      sewn: {LowTopSewn.tailored},
      over: LowInner(
        neck: 0.055,
        round: 2.2,
        end: LowInnerEnd.belt,
        bare: true,
      ),
    ),
    const {
      _top: 0xFFE8E0D0,
      _trim: 0xFF3A2A20,
      _outer: 0xFFE8702A,
      _under: 0xFF1E5A66,
    },
    const {
      _trim: 'Buttons',
      _outer: 'Pocket square',
      _under: 'Lining (her top under it)',
    },
    const [
      Colorway('Teal', {
        _top: 0xFF0F6A74,
        _trim: 0xFFF2C14A,
        _outer: 0xFFFF8A6A,
        _under: 0xFFFFE6D0,
      }),
      Colorway('Hot pink', {
        _top: 0xFFE03A7A,
        _trim: 0xFF2A1420,
        _outer: 0xFFFFE25A,
        _under: 0xFF2A1420,
      }),
      Colorway('Midnight violet', {
        _top: 0xFF33245E,
        _trim: 0xFFD3D7DD,
        _outer: 0xFFFF6AA8,
        _under: 0xFFC4F04A,
      }),
    ],
  ),
  lowTop(
    'low_tee_striped_short',
    'Striped tee, short sleeves',
    const LowTop(end: 0.35, ease: 0.014, box: 0.5, sleeve: 0.6, wide: 0.02),
    const LowTopLook(weave: LowTopWeave.stripes, at: 0.042),
    const {_top: 0xFFFFF4DC, _accent: 0xFF1F6AA8},
    const {_accent: 'Stripes'},
    const [
      Colorway('Tomato and pink', {_top: 0xFFFFC4D4, _accent: 0xFFD8402C}),
      Colorway('Mint and brown', {_top: 0xFFBCF0DA, _accent: 0xFF6A3A24}),
      Colorway('Violet and lime', {_top: 0xFF5A36A8, _accent: 0xFFC4F04A}),
    ],
  ),
  lowTop(
    'low_shirt_rolled',
    'Shirt, sleeves rolled up',
    const LowTop(
      neck: LowNeck.collar,
      end: 0.7,
      ease: 0.021,
      box: 0.75,
      sleeve: 0.95,
      wide: 0.024,
    ),
    const LowTopLook(
      cloth: LowTopCloth.cotton,
      collar: _top,
      sewn: {LowTopSewn.buttons, LowTopSewn.pocket, LowTopSewn.rolled},
    ),
    const {_top: 0xFF7FB4DC, _accent: 0xFFB8D8F0, _under: 0xFFFFF8EC},
    const {_accent: 'Rolled cuffs', _under: 'Buttons'},
    const [
      Colorway('Apricot', {
        _top: 0xFFF6A870,
        _accent: 0xFFFFD2AE,
        _under: 0xFF7A3A20,
      }),
      Colorway('Moss', {
        _top: 0xFF5E7A3A,
        _accent: 0xFF93AC68,
        _under: 0xFFF2E2B0,
      }),
      Colorway('Lilac', {
        _top: 0xFFB49AE0,
        _accent: 0xFFD8C8F4,
        _under: 0xFF3A2466,
      }),
    ],
  ),
  lowTop(
    'low_shirt_kurta',
    'Kurta shirt to the hips',
    const LowTop(
      neck: LowNeck.mock,
      end: 0.95,
      straight: true,
      ease: 0.02,
      box: 0.75,
      sleeve: 2,
      wide: 0.024,
    ),
    const LowTopLook(cloth: LowTopCloth.cotton, trims: {LowTopTrim.threadwork}),
    const {_top: 0xFFF0A02E, _accent: 0xFF8A1E4A, _under: 0xFFFFF0C8},
    const {_accent: 'Threadwork', _under: 'Buttons'},
    const [
      Colorway('Peacock', {
        _top: 0xFF0F7A80,
        _accent: 0xFFF6D06A,
        _under: 0xFFF6D06A,
      }),
      Colorway('Rose', {
        _top: 0xFFF29AB4,
        _accent: 0xFFFFFAF0,
        _under: 0xFFB01E5A,
      }),
      Colorway('Ivory and indigo', {
        _top: 0xFFF6F0E0,
        _accent: 0xFF2E3A9A,
        _under: 0xFFC89A3A,
      }),
    ],
  ),
  lowTop(
    'low_top_crochet_squares',
    'Crocheted squares over a plain top',
    const LowTop(
      end: -0.2,
      ease: 0.016,
      box: 0.45,
      sleeve: 0.7,
      wide: 0.022,
      tail: true,
    ),
    const LowTopLook(
      cloth: LowTopCloth.cotton,
      weave: LowTopWeave.crochet,
      at: 0.07,
      folds: 0.6,
      ring: _top,
    ),
    const {
      _top: 0xFFFFF2DC,
      _accent: 0xFFF0783A,
      _trim: 0xFF1F9A94,
      _under: 0xFF5A2A3C,
    },
    const {
      _accent: 'First rounds',
      _trim: 'Second rounds',
      _under: 'Plain top under it',
    },
    const [
      Colorway('Night garden', {
        _top: 0xFF1E1D2A,
        _accent: 0xFFFF6AA8,
        _trim: 0xFF8AE05A,
        _under: 0xFFF4EEDC,
      }),
      Colorway('Sherbet', {
        _top: 0xFFBCE8FA,
        _accent: 0xFFFFE25A,
        _trim: 0xFFFF9EC4,
        _under: 0xFFFFFFFF,
      }),
      Colorway('Brick and mustard', {
        _top: 0xFFA83E2C,
        _accent: 0xFFF2B632,
        _trim: 0xFFF6E8CC,
        _under: 0xFF22304A,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_pinstripe',
    slot: PartSlot.bottom,
    label: 'Short pinstriped skirt',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.046,
        length: 0.285,
        ease: 0.009,
        flare: 0.02,
        fan: 0.08,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.pins,
        at: 0.024,
        fade: 0,
      ),
      sewn: {LowSkirtSewn.band},
      folds: 0.3,
    ),
    own: const {_bottom: 0xFF2C2A48, _line: 0xFFF2B6CC},
    names: const {_line: 'Pinstripes'},
    colorways: const [
      Colorway('Bottle green and gold', {
        _bottom: 0xFF12483A,
        _line: 0xFFF2C14A,
      }),
      Colorway('Brick and cream', {_bottom: 0xFF9A3A2A, _line: 0xFFFFF0D8}),
      Colorway('Dove and violet', {_bottom: 0xFFB8BCC8, _line: 0xFF5A36A8}),
    ],
  ),
];
