// Dressed up, and not: a blazer, a tie, braces, a turban, a hooded vest,
// for people who had none of these to wear.
import '../parts.dart';
import 'low_hats.dart' show lowHat;
import 'low_parts.dart';
import 'low_tops.dart' show lowTop;
import 'ps2_paint.dart';
import 'ps2_shape.dart';

const _top = ColorChannel.top, _accent = ColorChannel.accent;
const _trim = ColorChannel.trim, _under = ColorChannel.under;
const _outer = ColorChannel.outer;
const _silk = ColorChannel.necklace, _mark = ColorChannel.pendant;
const _web = ColorChannel.belt, _hide = ColorChannel.belt2;
const _metal = ColorChannel.beltMetal;
const _hat = ColorChannel.hat, _hat2 = ColorChannel.hatAccent;

// Shut by a button under the chest (a height over it, half the width there).
const _lapelled = <double>[-0.055, 0, -0.05, 0, 0.12, 0.05, 0.2, 0.056];

LowPart _tie(
  String id,
  String label,
  LowTieStuff stuff,
  Map<String, int> own,
  Map<String, String> names,
  List<Colorway> ways,
) => LowPart(
  id: id,
  slot: PartSlot.neck,
  label: label,
  cut: const LowTieCut(),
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
];
