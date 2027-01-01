// The low-poly figures' glasses, from the owner's photos: a frame and
// see-through lenses, on any head, with any hair.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

const _frame = ColorChannel.frame, _two = ColorChannel.frame2;
const _lens = ColorChannel.lens, _metal = ColorChannel.frameMetal;

LowPart _glasses(
  String id,
  String label,
  LowGlasses shape,
  LowGlassesLook look,
  Map<String, int> own,
  List<Colorway> colorways, [
  Map<String, String> names = const {},
]) => LowPart(
  id: id,
  slot: PartSlot.face,
  label: label,
  cut: LowGlassesCut(shape),
  paint: LowGlassesPaint(look),
  own: own,
  names: names,
  colorways: colorways,
);

// Squarish plastic shades.
const _shades = LowGlasses(
  wide: 0.265,
  high: 0.185,
  apart: 0.172,
  square: 4,
  lift: 0.016,
  drop: 0.13,
  rim: 0.026,
  thick: 0.04,
  bridge: 0.558,
  arm: 0.034,
);
const _pushed = LowGlasses(
  wide: 0.265,
  high: 0.185,
  apart: 0.172,
  square: 4,
  lift: 0.016,
  drop: 0.13,
  rim: 0.026,
  thick: 0.04,
  bridge: 0.558,
  arm: 0.034,
  up: true,
);

final lowGlasses = <LowPart>[
  _glasses(
    'low_glasses_big_round',
    'Big round sunglasses',
    const LowGlasses(
      wide: 0.285,
      high: 0.235,
      apart: 0.182,
      y: 0.505,
      square: 2.3,
      rim: 0.028,
      deep: 0.024,
      wrap: 1.15,
      bridge: 0.54,
      thick: 0.03,
      arm: 0.04,
    ),
    const LowGlassesLook(shell: true, lens: 0.88, fade: 0.45),
    const {_frame: 0xFF2A1A14, _two: 0xFF6B3A1C, _lens: 0xFF3A2620},
    const [
      Colorway('Bone and rose', {
        _frame: 0xFFEDE3D2, _two: 0xFFD9C4A4, _lens: 0xFFB4476A, //
      }),
      Colorway('Pool and navy', {
        _frame: 0xFF1FA7B8, _two: 0xFF0F6F86, _lens: 0xFF1B2A55, //
      }),
      Colorway('Cherry and amber', {
        _frame: 0xFFA3162C, _two: 0xFF5E0B1C, _lens: 0xFFC67A1E, //
      }),
    ],
    const {_two: 'Marbling'},
  ),
  _glasses(
    'low_glasses_half_rim',
    'Half-rim glasses',
    const LowGlasses(
      wide: 0.25,
      high: 0.2,
      apart: 0.168,
      square: 2.5,
      lift: 0.022,
      rim: 0.03,
      low: 0.008,
      bridge: 0.55,
      thick: 0.014,
      arm: 0.028,
    ),
    const LowGlassesLook(halves: true, lens: 0.06, fade: 0),
    const {_frame: 0xFFE02A3C, _metal: 0xFFD9B25A, _lens: 0xFFF2F6F8},
    const [
      Colorway('Turquoise and silver', {
        _frame: 0xFF17A7A0, _metal: 0xFFC9CDD2, //
      }),
      Colorway('Grape and gold', {_frame: 0xFF6A2FA0, _metal: 0xFFE0B550}),
      Colorway('Black and steel', {_frame: 0xFF1D1D20, _metal: 0xFFB9BEC4}),
    ],
    const {_metal: 'Wire'},
  ),
  _glasses(
    'low_glasses_square_aviator',
    'Big square aviators',
    const LowGlasses(
      wide: 0.285,
      high: 0.23,
      apart: 0.176,
      y: 0.5,
      square: 3.4,
      drop: 0.2,
      rim: 0.02,
      deep: 0.022,
      bridge: 0.535,
      bar: 0.606,
      thick: 0.018,
      arm: 0.032,
    ),
    const LowGlassesLook(lens: 0.9, fade: 0.25),
    const {_frame: 0xFF17171A, _lens: 0xFF2B2624},
    const [
      Colorway('Tangerine and smoke', {
        _frame: 0xFFF07A1C, _lens: 0xFF3A3A40, //
      }),
      Colorway('White and blue', {_frame: 0xFFF1F0EA, _lens: 0xFF2C62C4}),
      Colorway('Olive and yellow', {_frame: 0xFF5C6432, _lens: 0xFFE0B21E}),
    ],
  ),
  _glasses(
    'low_glasses_wire_round',
    'Round wire sunglasses',
    const LowGlasses(
      wide: 0.225,
      high: 0.21,
      apart: 0.158,
      rim: 0.009,
      deep: 0.01,
      bridge: 0.552,
      thick: 0.01,
      arm: 0.012,
    ),
    const LowGlassesLook(metal: true, lens: 0.8, fade: 0.55),
    const {_metal: 0xFFD8AE62, _lens: 0xFF4A2440},
    const [
      Colorway('Silver and lemon', {_metal: 0xFFC8CCD2, _lens: 0xFFF0C92A}),
      Colorway('Black and red', {_metal: 0xFF2B2B30, _lens: 0xFFD0202C}),
      Colorway('Rose gold and mint', {_metal: 0xFFDA9A86, _lens: 0xFF2FB58E}),
    ],
  ),
  _glasses(
    'low_glasses_shades',
    'Plastic shades',
    _shades,
    const LowGlassesLook(lens: 0.88, fade: 0.2, studs: true),
    const {_frame: 0xFF8A3FE0, _metal: 0xFFD4D7DC, _lens: 0xFF36423F},
    const [
      Colorway('Lime and black', {_frame: 0xFFA6E022, _lens: 0xFF1C1C20}),
      Colorway('Hot pink and blue', {_frame: 0xFFF7378F, _lens: 0xFF2348B8}),
      Colorway('Black and orange', {_frame: 0xFF1A1A1E, _lens: 0xFFE8641A}),
    ],
    const {_metal: 'Studs'},
  ),
  _glasses(
    'low_glasses_clear',
    'Clear plastic shades',
    _shades,
    const LowGlassesLook(clear: true, lens: 0.6, fade: 0.3, studs: true),
    const {_frame: 0xFF9FE3F2, _metal: 0xFFD4D7DC, _lens: 0xFF3D7FD0},
    const [
      Colorway('Clear orange', {_frame: 0xFFFF9A3C, _lens: 0xFFB2441A}),
      Colorway('Clear green', {_frame: 0xFF7BE36A, _lens: 0xFF1E8A5A}),
      Colorway('Clear smoke and pink', {
        _frame: 0xFF9A9AA6, _lens: 0xFFE8559A, //
      }),
    ],
    const {_metal: 'Studs'},
  ),
  _glasses(
    'low_glasses_wrap',
    'Metal wrap sunglasses',
    const LowGlasses(
      wide: 0.31,
      high: 0.18,
      apart: 0.172,
      y: 0.505,
      square: 2.7,
      lift: 0.02,
      drop: 0.12,
      rim: 0.012,
      deep: 0.014,
      wrap: 1.7,
      bridge: 0.53,
      thick: 0.02,
      arm: 0.026,
    ),
    const LowGlassesLook(metal: true, lens: 0.72, fade: 0.75),
    const {_metal: 0xFFE3C9B4, _lens: 0xFF7A3B1C},
    const [
      Colorway('Silver and ice', {_metal: 0xFFCDD3DA, _lens: 0xFF3FA0D8}),
      Colorway('Gunmetal and violet', {_metal: 0xFF55585F, _lens: 0xFF7A34C0}),
      Colorway('Gold and green', {_metal: 0xFFE0B24A, _lens: 0xFF3B7F2C}),
    ],
  ),
  _glasses(
    'low_glasses_shooting',
    'Shooting glasses',
    const LowGlasses(
      wide: 0.32,
      high: 0.215,
      apart: 0.172,
      y: 0.505,
      square: 3,
      lift: 0.018,
      drop: 0.14,
      rim: 0.026,
      low: 0.006,
      deep: 0.02,
      wrap: 1.75,
      bridge: 0.545,
      thick: 0.022,
      arm: 0.04,
    ),
    const LowGlassesLook(lens: 0.3, fade: 0.1),
    const {_frame: 0xFF23242A, _lens: 0xFFFFC21E},
    const [
      Colorway('White and rose', {_frame: 0xFFF1EFEA, _lens: 0xFFFF6E8C}),
      Colorway('Orange and clear', {_frame: 0xFFF07A1C, _lens: 0xFFE8F4F8}),
      Colorway('Violet and ice', {_frame: 0xFF6A48C8, _lens: 0xFF6CC8F4}),
      Colorway('Black and smoke', {_frame: 0xFF1C1C20, _lens: 0xFF3C4048}),
    ],
  ),
  _glasses(
    'low_glasses_pushed_up',
    'Shades pushed up on the head',
    _pushed,
    const LowGlassesLook(lens: 0.88, fade: 0.2, studs: true),
    const {_frame: 0xFF8A3FE0, _metal: 0xFFD4D7DC, _lens: 0xFF36423F},
    const [
      Colorway('White and red', {_frame: 0xFFF3F1EC, _lens: 0xFFC92A2A}),
      Colorway('Yellow and black', {_frame: 0xFFF5D020, _lens: 0xFF1C1C20}),
      Colorway('Black and teal', {_frame: 0xFF1A1A1E, _lens: 0xFF16908C}),
    ],
    const {_metal: 'Studs'},
  ),
  _glasses(
    'low_glasses_spiral',
    'Joke goggles, spirals',
    const LowGlasses(
      wide: 0.29,
      high: 0.27,
      apart: 0.185,
      y: 0.51,
      square: 2,
      rim: 0.036,
      deep: 0.06,
      wrap: 1,
      bridge: 0.54,
      thick: 0.05,
      arm: 0.03,
    ),
    const LowGlassesLook(spiral: true, lens: 1, fade: 0),
    const {
      ColorChannel.frame: 0xFF1C1C20,
      ColorChannel.frame2: 0xFF1C1C20,
      ColorChannel.lens: 0xFFE8ECF0,
    },
    const [
      Colorway('Candy', {
        ColorChannel.frame: 0xFFFF4FA3,
        ColorChannel.frame2: 0xFFD8203E,
        ColorChannel.lens: 0xFFFFF4F8,
      }),
      Colorway('Acid', {
        ColorChannel.frame: 0xFF6A3CC0,
        ColorChannel.frame2: 0xFF3A1470,
        ColorChannel.lens: 0xFFB8F03C,
      }),
      Colorway('Sunny', {
        ColorChannel.frame: 0xFF2A6CF0,
        ColorChannel.frame2: 0xFFF0602A,
        ColorChannel.lens: 0xFFFFE04A,
      }),
    ],
    const {
      ColorChannel.frame2: 'Spiral',
      ColorChannel.lens: 'Behind the spiral',
    },
  ),
  _glasses(
    'low_glasses_cat',
    'Metal cat-eye glasses',
    const LowGlasses(
      wide: 0.27,
      high: 0.2,
      apart: 0.175,
      y: 0.515,
      square: 2.3,
      lift: 0.055,
      drop: -0.1,
      rim: 0.024,
      low: 0.009,
      deep: 0.012,
      bridge: 0.545,
      thick: 0.016,
      arm: 0.016,
    ),
    const LowGlassesLook(metal: true, lens: 0.05, fade: 0),
    const {ColorChannel.frameMetal: 0xFFE2B84A, ColorChannel.lens: 0xFFF4F6F4},
    const [
      Colorway('Rose', {
        ColorChannel.frameMetal: 0xFFE89A8A,
        ColorChannel.lens: 0xFFF8F0F0,
      }),
      Colorway('Silver', {
        ColorChannel.frameMetal: 0xFFD4D8E0,
        ColorChannel.lens: 0xFFF2F6F8,
      }),
      Colorway('Blue steel', {
        ColorChannel.frameMetal: 0xFF5A84D8,
        ColorChannel.lens: 0xFFF0F4FA,
      }),
    ],
    const {},
  ),
  _glasses(
    'low_glasses_leopard',
    'Leopard glasses',
    const LowGlasses(
      wide: 0.275,
      high: 0.205,
      apart: 0.178,
      square: 3.4,
      lift: 0.03,
      rim: 0.032,
      deep: 0.022,
      bridge: 0.55,
      thick: 0.034,
      arm: 0.034,
    ),
    const LowGlassesLook(spotted: true, lens: 0.05, fade: 0),
    const {
      ColorChannel.frame: 0xFFE0B878,
      ColorChannel.frame2: 0xFF241812,
      ColorChannel.lens: 0xFFF4F2EC,
    },
    const [
      Colorway('Pink', {
        ColorChannel.frame: 0xFFFF8CC0,
        ColorChannel.frame2: 0xFF4A1030,
        ColorChannel.lens: 0xFFFFF4F8,
      }),
      Colorway('Snow', {
        ColorChannel.frame: 0xFFF4F2EE,
        ColorChannel.frame2: 0xFF3A3A44,
        ColorChannel.lens: 0xFFF4F6F8,
      }),
      Colorway('Lime', {
        ColorChannel.frame: 0xFFB8E83C,
        ColorChannel.frame2: 0xFF1E3A16,
        ColorChannel.lens: 0xFFF4F8EC,
      }),
    ],
    const {ColorChannel.frame2: 'Spots'},
  ),
  _glasses(
    'low_glasses_square_huge',
    'Huge square glasses',
    const LowGlasses(
      wide: 0.29,
      high: 0.25,
      apart: 0.188,
      y: 0.505,
      square: 5,
      lift: 0.012,
      rim: 0.04,
      deep: 0.028,
      bridge: 0.555,
      thick: 0.045,
      arm: 0.044,
    ),
    const LowGlassesLook(lens: 0.05, fade: 0, studs: true),
    const {
      ColorChannel.frame: 0xFF1A1A1E,
      ColorChannel.frameMetal: 0xFFD4D8E0,
      ColorChannel.lens: 0xFFF2F4F6,
    },
    const [
      Colorway('Tomato', {
        ColorChannel.frame: 0xFFE0342A,
        ColorChannel.frameMetal: 0xFFF4D890,
        ColorChannel.lens: 0xFFFFF4F0,
      }),
      Colorway('Cobalt', {
        ColorChannel.frame: 0xFF2348D0,
        ColorChannel.frameMetal: 0xFFD4D8E0,
        ColorChannel.lens: 0xFFF0F4FF,
      }),
      Colorway('Mint', {
        ColorChannel.frame: 0xFF7ADCB8,
        ColorChannel.frameMetal: 0xFFFFFFFF,
        ColorChannel.lens: 0xFFF0FFF8,
      }),
    ],
    const {ColorChannel.frameMetal: 'Studs'},
  ),
  _glasses(
    'low_glasses_round_thick',
    'Round glasses, thick frames',
    const LowGlasses(
      wide: 0.25,
      high: 0.235,
      apart: 0.172,
      y: 0.51,
      square: 2,
      rim: 0.026,
      deep: 0.022,
      bridge: 0.54,
      thick: 0.026,
      arm: 0.026,
    ),
    const LowGlassesLook(faded: true, lens: 0.05, fade: 0, studs: true),
    const {
      ColorChannel.frame: 0xFF16161A,
      ColorChannel.frame2: 0xFF16161A,
      ColorChannel.frameMetal: 0xFFD4D8E0,
      ColorChannel.lens: 0xFFF2F4F6,
    },
    const [
      Colorway('Brown into honey', {
        ColorChannel.frame: 0xFF3A2016,
        ColorChannel.frame2: 0xFFE0A050,
        ColorChannel.frameMetal: 0xFFE6B740,
        ColorChannel.lens: 0xFFFAF4EA,
      }),
      Colorway('Wine into pink', {
        ColorChannel.frame: 0xFF5A1028,
        ColorChannel.frame2: 0xFFFF8CB4,
        ColorChannel.frameMetal: 0xFFD4D8E0,
        ColorChannel.lens: 0xFFFFF4F8,
      }),
      Colorway('Navy into sky', {
        ColorChannel.frame: 0xFF1E2C60,
        ColorChannel.frame2: 0xFF8ACCF0,
        ColorChannel.frameMetal: 0xFFD4D8E0,
        ColorChannel.lens: 0xFFF0F8FF,
      }),
    ],
    const {ColorChannel.frame2: 'Lower half', ColorChannel.frameMetal: 'Studs'},
  ),
  _glasses(
    'low_glasses_round_bridge',
    'Round glasses, metal bridge',
    const LowGlasses(
      wide: 0.228,
      high: 0.205,
      apart: 0.164,
      y: 0.518,
      square: 2,
      rim: 0.022,
      deep: 0.018,
      bridge: 0.565,
      thick: 0.012,
      arm: 0.026,
    ),
    const LowGlassesLook(wireBridge: true, lens: 0.05, fade: 0),
    const {_frame: 0xFF2A2020, _metal: 0xFFB8AA9C, _lens: 0xFFF2F4F6},
    const [
      Colorway('Bottle green and gold', {
        _frame: 0xFF1E5A44, _metal: 0xFFE2B84A, //
      }),
      Colorway('Brick and copper', {_frame: 0xFFB8442C, _metal: 0xFFD08A5C}),
      Colorway('Violet and silver', {_frame: 0xFF5A3A9C, _metal: 0xFFD4D8E0}),
    ],
    const {_metal: 'Bridge'},
  ),
];
