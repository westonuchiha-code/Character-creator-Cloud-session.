// The low-poly figures' hats and headbands, from the owner's photos. Any
// of them goes on any hairstyle: the hair lies flat under it.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

const _hat = ColorChannel.hat, _accent = ColorChannel.hatAccent;
const _trim = ColorChannel.hatTrim;

LowPart _lowHat(
  String id,
  String label,
  LowHat shape,
  LowHatLook look,
  Map<String, int> own,
  Map<String, String> names,
  List<Colorway> colorways,
) => LowPart(
  id: id,
  slot: PartSlot.head,
  label: label,
  cut: LowHatCut(shape),
  paint: LowHatPaint(look),
  own: own,
  names: names,
  colorways: colorways,
);

// Straight round above the brows, down over the tops of the ears.
const _knitLine = [0.0, 0.68, 45.0, 0.67, 90.0, 0.56, 135.0, 0.42, 180.0, 0.36];
const _capLine = [0.0, 0.74, 45.0, 0.72, 90.0, 0.62, 135.0, 0.48, 180.0, 0.42];

const _peak = [
  -62.0, 0.0, -48.0, 0.04, -25.0, 0.076, 0.0, 0.085, //
  25.0, 0.076, 48.0, 0.04, 62.0, 0.0, //
];

final lowHats = <LowPart>[
  _lowHat(
    'low_hat_beanie_ribbed',
    'Slouchy ribbed beanie',
    const LowHat(
      line: _knitLine,
      turned: 0.17,
      rows: [(0, 0.014), (0.55, 0.022), (1, 0.028)],
      peak: 1.17,
      square: 2.4,
      lean: 0.03,
    ),
    const LowHatLook(LowHatStuff.knit),
    const {_hat: 0xFF5A5C5E},
    const {},
    const [
      Colorway('Mustard', {_hat: 0xFFD9A021}),
      Colorway('Forest', {_hat: 0xFF1F5A3C}),
      Colorway('Bubblegum', {_hat: 0xFFF283B6}),
    ],
  ),
  _lowHat(
    'low_hat_beanie_badge',
    'Short beanie with a badge',
    const LowHat(
      line: [0, 0.7, 45, 0.69, 90, 0.6, 135, 0.48, 180, 0.42],
      turned: 0.16,
      rows: [(0, 0.012), (0.55, 0.014), (1, 0.014)],
      peak: 1.1,
    ),
    const LowHatLook(LowHatStuff.knit, badge: true),
    const {_hat: 0xFF2C3658, _accent: 0xFFC9964A},
    const {_accent: 'Badge'},
    const [
      Colorway('Brick and mint', {_hat: 0xFFA8412C, _accent: 0xFFA6E8CF}),
      Colorway('Purple and lime', {_hat: 0xFF5B3A93, _accent: 0xFFC6F03C}),
      Colorway('Cream and cherry', {_hat: 0xFFE9DFC6, _accent: 0xFFC22B3B}),
    ],
  ),
  _lowHat(
    'low_hat_beanie_tall',
    'Tall striped beanie',
    const LowHat(
      line: _knitLine,
      turned: 0.24,
      rows: [(0, 0.014), (0.55, 0.018), (1, 0.022)],
      peak: 1.33,
      square: 3,
    ),
    const LowHatLook(
      LowHatStuff.knit,
      stripes: [(0.36, 1), (0.52, 2), (0.76, 0), (1, 1)],
    ),
    const {_hat: 0xFF26305A, _accent: 0xFFB4DC2A, _trim: 0xFF9DBFEA},
    const {_accent: 'Stripe', _trim: 'Second stripe'},
    const [
      Colorway('Cocoa, peach and sky', {
        _hat: 0xFF5A3426,
        _accent: 0xFFFFB07C,
        _trim: 0xFF7FD0E8,
      }),
      Colorway('Plum, tangerine and mint', {
        _hat: 0xFF4D2058,
        _accent: 0xFFF5802A,
        _trim: 0xFF9FE6C4,
      }),
    ],
  ),
  _lowHat(
    'low_hat_beanie_stripes',
    'Close beanie, stripes all the way',
    const LowHat(
      line: [0, 0.74, 45, 0.72, 90, 0.6, 135, 0.46, 180, 0.4],
      rows: [(0, 0.013), (0.35, 0.015), (0.7, 0.016), (1, 0.016)],
      peak: 1.11,
    ),
    const LowHatLook(
      LowHatStuff.knit,
      stripes: [
        (0.2, 0),
        (0.3, 1),
        (0.42, 2),
        (0.54, 0),
        (0.64, 1),
        (0.8, 2),
        (1, 0), //
      ],
    ),
    const {_hat: 0xFF1F5F66, _accent: 0xFFE8B23A, _trim: 0xFFC9502E},
    const {_accent: 'Stripe', _trim: 'Second stripe'},
    const [
      Colorway('Grape, pink and lemon', {
        _hat: 0xFF4B2C82,
        _accent: 0xFFF57FB0,
        _trim: 0xFFF4E04A,
      }),
      Colorway('Black, red and white', {
        _hat: 0xFF232327,
        _accent: 0xFFC8262F,
        _trim: 0xFFEDEBE4,
      }),
    ],
  ),
  // ------------------------------------------------------------ caps
  _lowHat(
    'low_hat_cap_flat',
    'Flat-peak cap',
    const LowHat(
      line: _capLine,
      rows: [(0, 0.013), (0.6, 0.02), (1, 0.022)],
      peak: 1.13,
      square: 2.5,
      brim: LowBrim(-62, 62, _peak, [0, 0.008], bow: 0.006),
    ),
    const LowHatLook(LowHatStuff.cap, brimColor: 0, underColor: 1),
    const {_hat: 0xFF232C4C, _accent: 0xFF2C8A54},
    const {_accent: 'Under the peak'},
    const [
      Colorway('Orange and purple', {_hat: 0xFFF07C1E, _accent: 0xFF5C2E91}),
      Colorway('Teal and coral', {_hat: 0xFF0E7C80, _accent: 0xFFFF7F66}),
      Colorway('Cream and wine', {_hat: 0xFFEDE3CB, _accent: 0xFF7A1E34}),
    ],
  ),
  _lowHat(
    'low_hat_cap_curved',
    'Curved-peak cap',
    const LowHat(
      line: _capLine,
      rows: [(0, 0.012), (0.6, 0.015), (1, 0.015)],
      peak: 1.1,
      brim: LowBrim(-62, 62, _peak, [0, 0.018], bow: 0.024),
    ),
    const LowHatLook(LowHatStuff.cap, brimColor: 1, underColor: 1),
    const {_hat: 0xFFEDE8DC, _accent: 0xFF2F6BB0},
    const {_accent: 'Peak and button'},
    const [
      Colorway('Lemon and black', {_hat: 0xFFF2D633, _accent: 0xFF26262B}),
      Colorway('Pink and maroon', {_hat: 0xFFF3A6C4, _accent: 0xFF6E1A34}),
      Colorway('Olive and rust', {_hat: 0xFF6D7440, _accent: 0xFFB9502A}),
    ],
  ),
  _lowHat(
    'low_hat_cap_backwards',
    'Cap worn backwards',
    const LowHat(
      line: [0, 0.76, 45, 0.73, 90, 0.62, 135, 0.46, 180, 0.38],
      rows: [(0, 0.012), (0.6, 0.017), (1, 0.018)],
      peak: 1.12,
      square: 2.4,
      brim: LowBrim(
        118,
        242,
        [
          -180, 0.074, -155, 0.066, -132, 0.034, -118, 0, 118, 0, //
          132, 0.034, 155, 0.066, 180, 0.074, 205, 0.066, 228, 0.034, 242, 0,
        ],
        [0, 0.022],
        bow: 0.012,
      ),
    ),
    const LowHatLook(
      LowHatStuff.cap,
      backwards: true,
      brimColor: 1,
      underColor: 1,
    ),
    const {_hat: 0xFFF08A1E, _accent: 0xFFD9331F},
    const {_accent: 'Peak and strap'},
    const [
      Colorway('Violet and mint', {_hat: 0xFF6A48B0, _accent: 0xFF8FE3BE}),
      Colorway('Black and lime', {_hat: 0xFF26262B, _accent: 0xFFB6E21E}),
      Colorway('Sky and navy', {_hat: 0xFF7DBDE8, _accent: 0xFF1E2B58}),
    ],
  ),
  _lowHat(
    'low_hat_newsboy',
    'Newsboy cap',
    const LowHat(
      line: _capLine,
      rows: [(0, 0.013), (0.18, 0.014), (0.45, 0.036), (1, 0.046)],
      peak: 1.1,
      square: 2.8,
      brim: LowBrim(
        -58,
        58,
        [-58, 0, -42, 0.024, -20, 0.042, 0, 0.046, 20, 0.042, 42, 0.024, 58, 0],
        [0, 0.018],
        bow: 0.014,
      ),
    ),
    const LowHatLook(LowHatStuff.newsboy),
    const {_hat: 0xFF26252A},
    const {},
    const [
      Colorway('Cream', {_hat: 0xFFE2D6BD}),
      Colorway('Berry', {_hat: 0xFF8E2350}),
      Colorway('Moss', {_hat: 0xFF69743A}),
      Colorway('Powder blue', {_hat: 0xFF9CC3E0}),
    ],
  ),
  _lowHat(
    'low_hat_bucket',
    'Bucket hat',
    const LowHat(
      line: [0, 0.76, 45, 0.74, 90, 0.68, 135, 0.6, 180, 0.57],
      rows: [(0, 0.016), (0.55, 0.019), (1, 0.02)],
      peak: 1.1,
      square: 5,
      brim: LowBrim(-180, 180, [0, 0.05], [0, 0.044]),
    ),
    const LowHatLook(LowHatStuff.bucket, underColor: 1),
    const {_hat: 0xFF50524B, _accent: 0xFF3C3E39},
    const {_accent: 'Under the brim'},
    const [
      Colorway('Stone and orange', {_hat: 0xFFB8B4A6, _accent: 0xFFF07C2A}),
      Colorway('Turquoise and pink', {_hat: 0xFF25B2B0, _accent: 0xFFF58BB8}),
      Colorway('Purple and yellow', {_hat: 0xFF63409C, _accent: 0xFFF2D83A}),
    ],
  ),
  _lowHat(
    'low_hat_crochet',
    'Crochet cap with flowers',
    const LowHat(
      line: [0, 0.76, 45, 0.7, 90, 0.52, 135, 0.4, 180, 0.34],
      rows: [(0, 0.011), (0.4, 0.015), (0.75, 0.015), (1, 0.014)],
      peak: 1.09,
      tails: [
        LowTail(
          deg: 96,
          from: 0.55,
          length: 0.95,
          out: 0.02,
          thick: 0.0055,
          tip: 1,
        ),
      ],
    ),
    const LowHatLook(LowHatStuff.crochet),
    const {_hat: 0xFFF2EFE8, _accent: 0xFFFFFFFF, _trim: 0xFFF0CE6A},
    const {_accent: 'Flowers and ties', _trim: 'Flower middles'},
    const [
      Colorway('Lilac and lemon', {
        _hat: 0xFFB59BDC,
        _accent: 0xFFF5E67A,
        _trim: 0xFFF08A3C,
      }),
      Colorway('Aqua and coral', {
        _hat: 0xFF66C9C4,
        _accent: 0xFFFF8C78,
        _trim: 0xFFFFF0C8,
      }),
    ],
  ),
  // ------------------------------------------------------------ tied on
  _lowHat(
    'low_hat_bandana',
    'Bandana tied over the head',
    const LowHat(
      line: [0, 0.78, 45, 0.73, 90, 0.58, 135, 0.42, 180, 0.34],
      rows: [(0, 0.01), (0.5, 0.015), (1, 0.015)],
      peak: 1.085,
      tails: [
        LowTail(
          deg: 172,
          from: 0.4,
          length: 0.42,
          out: 0.035,
          thick: 0.016,
          tip: 0.7,
        ),
      ],
    ),
    const LowHatLook(LowHatStuff.bandana),
    const {_hat: 0xFFB71F2E, _accent: 0xFF2A1518},
    const {_accent: 'Print'},
    const [
      Colorway('Emerald and cream', {_hat: 0xFF14794E, _accent: 0xFFF3EBD2}),
      Colorway('Tangerine and navy', {_hat: 0xFFF28A2C, _accent: 0xFF1D2A5C}),
      Colorway('Lavender and plum', {_hat: 0xFFC0A6E6, _accent: 0xFF4F2160}),
    ],
  ),
  _lowHat(
    'low_hat_bandana_band',
    'Bandana as a wide headband',
    const LowHat(
      line: [0, 0.68, 45, 0.67, 90, 0.58, 135, 0.46, 180, 0.42],
      band: 0.2,
    ),
    const LowHatLook(LowHatStuff.bandana),
    const {_hat: 0xFF232B50, _accent: 0xFFB9BCD6},
    const {_accent: 'Print'},
    const [
      Colorway('Yellow and black', {_hat: 0xFFF0C92C, _accent: 0xFF26262B}),
      Colorway('Pink and red', {_hat: 0xFFF5A3C0, _accent: 0xFFB8203A}),
      Colorway('Sea green and cream', {_hat: 0xFF2C8C7C, _accent: 0xFFF6EDD4}),
    ],
  ),
  _lowHat(
    'low_hat_sweatband',
    'Sweatband',
    const LowHat(
      line: [0, 0.72, 45, 0.7, 90, 0.6, 135, 0.48, 180, 0.44],
      band: 0.14,
    ),
    const LowHatLook(LowHatStuff.terry, stripes: [(1, 1)]),
    const {_hat: 0xFF8A3FD0, _accent: 0xFF9C55E0},
    const {_accent: 'Stripe'},
    const [
      Colorway('White, red stripe', {_hat: 0xFFF2EFE8, _accent: 0xFFD23A2E}),
      Colorway('Lime, pink stripe', {_hat: 0xFFB9E334, _accent: 0xFFF2559C}),
      Colorway('Navy, gold stripe', {_hat: 0xFF223061, _accent: 0xFFF0B52E}),
    ],
  ),
  _lowHat(
    'low_hat_hairband',
    'Soft headband',
    const LowHat(
      line: [0, 0.82, 30, 0.81, 60, 0.74, 90, 0.52, 135, 0.3, 180, 0.22],
      band: 0.12,
    ),
    const LowHatLook(LowHatStuff.bandana, print: false),
    const {_hat: 0xFFF1EEE9},
    const {},
    const [
      Colorway('Hot pink', {_hat: 0xFFFF4FA3}),
      Colorway('Sunflower', {_hat: 0xFFF4B81E}),
      Colorway('Jade', {_hat: 0xFF1E9E78}),
    ],
  ),
  // ------------------------------------------------------ over the ears
  _lowHat(
    'low_hat_ear_defenders',
    'Ear defenders',
    // (The band's numbers: the hair goes on above and below them.)
    const LowHat(line: [0, 0.9], band: 0.05, cups: true),
    const LowHatLook(LowHatStuff.cups),
    const {_hat: 0xFFE8482C, _accent: 0xFF2A2B33, _trim: 0xFF3A3C48},
    const {_hat: 'Cups', _accent: 'Cushions', _trim: 'Headband'},
    const [
      Colorway('Lime and violet', {
        _hat: 0xFFA8DC30,
        _accent: 0xFF3A2A5C,
        _trim: 0xFF6A48B0,
      }),
      Colorway('Sky, cream and coral', {
        _hat: 0xFF4FB4E4,
        _accent: 0xFFF4E8D0,
        _trim: 0xFFFF7864,
      }),
      Colorway('Yellow and black', {
        _hat: 0xFFF6C21C,
        _accent: 0xFF1E1E22,
        _trim: 0xFF26262B,
      }),
      Colorway('Olive and rust', {
        _hat: 0xFF66703C,
        _accent: 0xFF2C2A26,
        _trim: 0xFFB4562C,
      }),
    ],
  ),
  // ------------------------------------------------------ later photos
  _lowHat(
    'low_hat_beret',
    'Beret with a pin',
    const LowHat(
      line: [0, 0.81, 45, 0.77, 90, 0.68, 135, 0.56, 180, 0.52],
      rows: [(0, 0.012), (0.2, 0.014), (0.5, 0.042), (0.84, 0.056), (1, 0.05)],
      peak: 1.07,
      square: 2.6,
      lean: 0.03,
      side: 0.022,
    ),
    const LowHatLook(LowHatStuff.felt),
    const {_hat: 0xFFB58A60, _accent: 0xFF5A3A26, _trim: 0xFF8A1E2C},
    const {_accent: 'Edge', _trim: 'Pin'},
    const [
      Colorway('Scarlet', {
        _hat: 0xFFC8202E,
        _accent: 0xFF6A0F1A,
        _trim: 0xFFFFE08A,
      }),
      Colorway('Black and pink', {
        _hat: 0xFF26252B,
        _accent: 0xFF3A3942,
        _trim: 0xFFFF6FB0,
      }),
      Colorway('Teal and orange', {
        _hat: 0xFF157A80,
        _accent: 0xFF0B4A50,
        _trim: 0xFFFF9A3A,
      }),
    ],
  ),
  _lowHat(
    'low_hat_cloche',
    'Cloche with a ribbon',
    const LowHat(
      line: [0, 0.7, 45, 0.66, 90, 0.5, 135, 0.36, 180, 0.3],
      rows: [(0, 0.016), (0.3, 0.017), (0.65, 0.021), (1, 0.021)],
      peak: 1.12,
      square: 2.4,
      brim: LowBrim(-180, 180, [0, 0.012, 90, 0.017], [0, 0.026], bow: 0),
    ),
    const LowHatLook(LowHatStuff.felt, ribbon: true),
    const {_hat: 0xFFC49A74, _accent: 0xFF6A4430, _trim: 0xFF2A2024},
    const {_accent: 'Ribbon', _trim: 'Flower pin'},
    const [
      Colorway('Plum and gold', {
        _hat: 0xFF6A2A5E,
        _accent: 0xFFE8B84A,
        _trim: 0xFFFFE9C0,
      }),
      Colorway('Powder blue and red', {
        _hat: 0xFFA4C8E4,
        _accent: 0xFFC8283A,
        _trim: 0xFFFFFFFF,
      }),
      Colorway('Moss and peach', {
        _hat: 0xFF66763A,
        _accent: 0xFFFFB88A,
        _trim: 0xFFFF7A5A,
      }),
    ],
  ),
  _lowHat(
    'low_hat_sailor',
    'Sailor hat, brim turned up',
    const LowHat(
      line: [0, 0.86, 45, 0.83, 90, 0.75, 135, 0.66, 180, 0.62],
      rows: [(0, 0.012), (0.55, 0.016), (1, 0.014)],
      turned: 0.15,
      peak: 1.12,
      square: 2.8,
    ),
    const LowHatLook(LowHatStuff.canvas),
    const {_hat: 0xFFF4F4F5, _accent: 0xFF2B3A78},
    const {_accent: 'Stripe'},
    const [
      Colorway('Navy and white', {_hat: 0xFF232C56, _accent: 0xFFFFFFFF}),
      Colorway('Mint and coral', {_hat: 0xFFBDF0DA, _accent: 0xFFFF6A55}),
      Colorway('Pink and grape', {_hat: 0xFFFBC2D8, _accent: 0xFF6A3AA0}),
    ],
  ),
  _lowHat(
    'low_hat_helmet_moto',
    'Motocross helmet and goggles',
    const LowHat(
      line: [0, 0.8, 60, 0.79, 90, 0.4, 135, 0.12, 180, 0.08],
      rows: [(0, 0.03)],
      helmet: true,
      brim: LowBrim(
        -52,
        52,
        [
          -52, 0.02, -40, 0.066, -20, 0.088, 0, 0.092, 20, 0.088, 40, 0.066, //
          52, 0.02,
        ],
        [0, 0.014],
        bow: 0.018,
      ),
    ),
    const LowHatLook(LowHatStuff.helmet, brimColor: 0, underColor: 1),
    const {_hat: 0xFFF2F3F6, _accent: 0xFFF0409A, _trim: 0xFF38B8F0},
    const {
      _hat: 'Shell',
      _accent: 'Flashes and goggles',
      _trim: 'Lens and stripes',
    },
    const [
      Colorway('Black, lime and orange', {
        _hat: 0xFF26272C,
        _accent: 0xFFB8F02E,
        _trim: 0xFFFF8A2B,
      }),
      Colorway('Yellow, blue and red', {
        _hat: 0xFFFFD21E,
        _accent: 0xFF2350C8,
        _trim: 0xFFE8382E,
      }),
      Colorway('Red, white and gold', {
        _hat: 0xFFC8202E,
        _accent: 0xFFF6F4F0,
        _trim: 0xFFF0B52E,
      }),
    ],
  ),
];
