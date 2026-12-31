// The low-poly figures' belts and hip chains, from the owner's photos.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

const _belt = ColorChannel.belt, _belt2 = ColorChannel.belt2;
const _metal = ColorChannel.beltMetal;
const _silver = 0xFFD3D7DD, _gold = 0xFFE6B740, _brass = 0xFFB98A3C;
const _steel = 0xFF7D828C, _rose = 0xFFE39C86, _black = 0xFF1D1B1F;

LowPart _part(
  String id,
  String label,
  LowWaistCut cut,
  Map<String, int> own,
  List<Colorway> colorways,
  Map<String, String> names,
) => LowPart(
  id: id,
  slot: PartSlot.waist,
  label: label,
  cut: cut,
  paint: const LowGearPaint(),
  own: own,
  names: names,
  colorways: colorways,
);

const _chainWays = [
  Colorway('Gold', {_metal: _gold}),
  Colorway('Dark steel', {_metal: _steel}),
  Colorway('Rose gold', {_metal: _rose}),
];
const _hipChains = [
  LowSwag(LowLinks.curb, from: 14, to: 118, start: 0.045, end: 0.02, sag: 0.03),
  LowSwag(
    LowLinks.cable,
    from: 16,
    to: 119,
    start: 0.055,
    end: 0.022,
    sag: 0.075,
  ),
  LowSwag(
    LowLinks.cable,
    from: 18,
    to: 120,
    start: 0.06,
    end: 0.024,
    sag: 0.115,
  ),
  LowSwag(
    LowLinks.curb,
    from: 20,
    to: 121,
    start: 0.065,
    end: 0.026,
    sag: 0.17,
  ),
];
const _wallet = LowSwag(LowLinks.curb, from: 26, to: 132, sag: 0.25);

final lowBelts = <LowPart>[
  _part(
    'low_belt_square_buckle',
    'Leather belt, square buckle',
    const LowWaistCut(
      belt: LowBelt(LowBeltKind.leather, buckle: LowBeltBuckle.square),
    ),
    const {_belt: _black, _metal: _silver},
    const [
      Colorway('Oxblood and brass', {_belt: 0xFF6A1B22, _metal: _brass}),
      Colorway('White and gold', {_belt: 0xFFEFECE6, _metal: _gold}),
      Colorway('Cobalt and silver', {_belt: 0xFF2443B8, _metal: _silver}),
    ],
    const {_belt: 'Belt', _metal: 'Buckle'},
  ),
  _part(
    'low_belt_web',
    'Web belt, flat buckle',
    const LowWaistCut(
      belt: LowBelt(LowBeltKind.web, buckle: LowBeltBuckle.plate),
    ),
    const {_belt: 0xFFD9CDAE, _belt2: 0xFFD9CDAE, _metal: _silver},
    const [
      Colorway('Orange, navy edges', {
        _belt: 0xFFFF7A2A, _belt2: 0xFF1B2A66, _metal: _silver, //
      }),
      Colorway('Lime, purple edges', {
        _belt: 0xFFA9E02A, _belt2: 0xFF5A2A9A, _metal: _steel, //
      }),
      Colorway('Red, white edges', {
        _belt: 0xFFD0202E, _belt2: 0xFFF2EFE8, _metal: _silver, //
      }),
    ],
    const {_belt: 'Belt', _belt2: 'Edges', _metal: 'Buckle'},
  ),
  _part(
    'low_belt_duty',
    'Duty belt, pouches and a radio',
    const LowWaistCut(
      belt: LowBelt(
        LowBeltKind.leather,
        high: 0.044,
        buckle: LowBeltBuckle.square,
      ),
      pouches: true,
    ),
    const {_belt: 0xFF26262B, _belt2: 0xFF2E2E34, _metal: _silver},
    const [
      Colorway('Tan and brass', {
        _belt: 0xFF8A5A30, _belt2: 0xFFB07A42, _metal: _brass, //
      }),
      Colorway('Navy and orange', {
        _belt: 0xFF1E2A54, _belt2: 0xFFF0782A, _metal: _silver, //
      }),
      Colorway('Moss and gold', {
        _belt: 0xFF3A4426, _belt2: 0xFF5E6E3A, _metal: _gold, //
      }),
    ],
    const {_belt: 'Belt', _belt2: 'Pouches', _metal: 'Buckle and studs'},
  ),
  _part(
    'low_belt_eyelets',
    'Two rows of eyelets',
    const LowWaistCut(
      belt: LowBelt(
        LowBeltKind.eyelets,
        high: 0.036,
        buckle: LowBeltBuckle.square,
      ),
    ),
    const {_belt: _black, _metal: _silver},
    const [
      Colorway('Hot pink', {_belt: 0xFFFF3F98, _metal: _silver}),
      Colorway('White and steel', {_belt: 0xFFEFECE6, _metal: _steel}),
      Colorway('Teal and gold', {_belt: 0xFF12807E, _metal: _gold}),
    ],
    const {_belt: 'Belt', _metal: 'Eyelets and buckle'},
  ),
  _part(
    'low_belt_concho',
    'Slung belt of studded plates',
    const LowWaistCut(
      belt: LowBelt(LowBeltKind.conchos, high: 0.046, low: 0.034, tilt: 0.014),
    ),
    const {_belt: 0xFF3A2A20, _metal: _brass},
    const [
      Colorway('Turquoise and silver', {_belt: 0xFF1E8F92, _metal: _silver}),
      Colorway('Rust and gold', {_belt: 0xFF9C4320, _metal: _gold}),
      Colorway('Black and silver', {_belt: _black, _metal: _silver}),
    ],
    const {_belt: 'Plates', _metal: 'Studs and rings'},
  ),
  _part(
    'low_chain_waist_ovals',
    'Waist chain of ovals',
    const LowWaistCut(
      belt: LowBelt(LowBeltKind.ovals, high: 0.019, low: -0.024),
    ),
    const {_metal: _gold, _belt2: 0xFFF3E2B0},
    const [
      Colorway('Silver and turquoise', {_metal: _silver, _belt2: 0xFF2BB7AE}),
      Colorway('Gold and ruby', {_metal: _gold, _belt2: 0xFFC0182F}),
      Colorway('Rose gold and pearl', {_metal: _rose, _belt2: 0xFFF6F1EA}),
    ],
    const {_metal: 'Chain', _belt2: 'Middles'},
  ),
  _part(
    'low_chain_wallet',
    'Wallet chain',
    const LowWaistCut(swags: [_wallet]),
    const {_metal: _silver},
    _chainWays,
    const {_metal: 'Chain'},
  ),
  _part(
    'low_chain_short_double',
    'Short double chain',
    const LowWaistCut(
      swags: [
        LowSwag(LowLinks.cable, from: 36, to: 104, start: 0.045, sag: 0.115),
        LowSwag(LowLinks.curb, from: 36, to: 106, start: 0.045, sag: 0.15),
      ],
    ),
    const {_metal: _silver},
    _chainWays,
    const {_metal: 'Chains'},
  ),
  _part(
    'low_belt_web_wallet_chain',
    'Web belt and wallet chain',
    const LowWaistCut(
      belt: LowBelt(LowBeltKind.web, buckle: LowBeltBuckle.plate),
      swags: [_wallet],
    ),
    const {_belt: 0xFFD9CDAE, _belt2: 0xFFD9CDAE, _metal: _silver},
    const [
      Colorway('Black, red edges', {
        _belt: _black, _belt2: 0xFFD0202E, _metal: _silver, //
      }),
      Colorway('Sky, yellow edges', {
        _belt: 0xFF58B4EA, _belt2: 0xFFFFD84A, _metal: _silver, //
      }),
      Colorway('Plum, gold chain', {
        _belt: 0xFF4A1F4E, _belt2: 0xFF4A1F4E, _metal: _gold, //
      }),
    ],
    const {_belt: 'Belt', _belt2: 'Edges', _metal: 'Buckle and chain'},
  ),
  _part(
    'low_belt_hip_chains',
    'Eyelet belt and four hip chains',
    const LowWaistCut(
      belt: LowBelt(
        LowBeltKind.eyelets,
        high: 0.036,
        buckle: LowBeltBuckle.square,
      ),
      swags: _hipChains,
    ),
    const {_belt: _black, _metal: _silver},
    const [
      Colorway('Red and steel', {_belt: 0xFFB3182A, _metal: _steel}),
      Colorway('White and gold', {_belt: 0xFFEFECE6, _metal: _gold}),
      Colorway('Purple and silver', {_belt: 0xFF5A2A9A, _metal: _silver}),
    ],
    const {_belt: 'Belt', _metal: 'Chains and eyelets'},
  ),
  _part(
    'low_belt_western',
    'Western belt, big buckle',
    const LowWaistCut(
      belt: LowBelt(
        LowBeltKind.leather,
        high: 0.038,
        buckle: LowBeltBuckle.western,
      ),
    ),
    const {ColorChannel.belt: 0xFF6A3A22, ColorChannel.beltMetal: 0xFFD8B060},
    const [
      Colorway('Black and silver', {
        ColorChannel.belt: 0xFF1D1B1F,
        ColorChannel.beltMetal: 0xFFD3D7DD,
      }),
      Colorway('Turquoise and brass', {
        ColorChannel.belt: 0xFF1F9A98,
        ColorChannel.beltMetal: 0xFFC89A48,
      }),
      Colorway('Red and silver', {
        ColorChannel.belt: 0xFFB0202E,
        ColorChannel.beltMetal: 0xFFD3D7DD,
      }),
    ],
    const {ColorChannel.belt: 'Belt', ColorChannel.beltMetal: 'Buckle'},
  ),
  _part(
    'low_belt_butterfly',
    'Belt with a butterfly',
    const LowWaistCut(
      belt: LowBelt(
        LowBeltKind.leather,
        high: 0.032,
        buckle: LowBeltBuckle.butterfly,
      ),
      swags: [
        LowSwag(
          LowLinks.curb,
          from: 14,
          to: 118,
          start: 0.045,
          end: 0.02,
          sag: 0.03,
        ),
      ],
    ),
    const {
      ColorChannel.belt: 0xFF1E3E9A,
      ColorChannel.belt2: 0xFF9A3048,
      ColorChannel.beltMetal: 0xFFD3D7DD,
    },
    const [
      Colorway('Black, orange wings', {
        ColorChannel.belt: 0xFF1D1B1F,
        ColorChannel.belt2: 0xFFFF8A1E,
        ColorChannel.beltMetal: 0xFFE6B740,
      }),
      Colorway('White, violet wings', {
        ColorChannel.belt: 0xFFF0EDE6,
        ColorChannel.belt2: 0xFF7A4CC8,
        ColorChannel.beltMetal: 0xFFD3D7DD,
      }),
      Colorway('Pink, turquoise wings', {
        ColorChannel.belt: 0xFFF578B0,
        ColorChannel.belt2: 0xFF1FB4B0,
        ColorChannel.beltMetal: 0xFFE6B740,
      }),
    ],
    const {
      ColorChannel.belt: 'Belt',
      ColorChannel.belt2: 'Wings',
      ColorChannel.beltMetal: 'Metal',
    },
  ),
  _part(
    'low_belt_pyramids',
    'Pyramid-stud belt and a chain',
    const LowWaistCut(
      belt: LowBelt(
        LowBeltKind.pyramids,
        high: 0.036,
        buckle: LowBeltBuckle.square,
      ),
      swags: [LowSwag(LowLinks.curb, from: 26, to: 132, sag: 0.17)],
    ),
    const {_belt: 0xFF1C1B1F, _metal: 0xFFD3D7DD},
    const [
      Colorway('White and steel', {_belt: 0xFFEFECE6, _metal: 0xFF7D828C}),
      Colorway('Red and gold', {_belt: 0xFFA81C28, _metal: 0xFFE6B740}),
      Colorway('Pink and silver', {_belt: 0xFFFF5BA8, _metal: 0xFFD3D7DD}),
    ],
    const {_belt: 'Leather', _metal: 'Studs and chain'},
  ),
  _part(
    'low_belt_rounds',
    'Belt of brass rounds',
    const LowWaistCut(
      belt: LowBelt(LowBeltKind.rounds, high: 0.05, low: 0.012, tilt: 0.02),
    ),
    const {_belt: 0xFF1E1D21, _belt2: 0xFFB87848, _metal: 0xFFD8A848},
    const [
      Colorway('Steel', {
        _belt: 0xFF1E1D21,
        _belt2: 0xFF5A6070,
        _metal: 0xFFC4CAD4,
      }),
      Colorway('Copper on olive', {
        _belt: 0xFF4A5230,
        _belt2: 0xFFE0C080,
        _metal: 0xFFC87848,
      }),
      Colorway('Black and gold', {
        _belt: 0xFF141418,
        _belt2: 0xFFE6B740,
        _metal: 0xFF3E3E48,
      }),
    ],
    const {_belt: 'Webbing', _belt2: 'Tips', _metal: 'Cases'},
  ),
  _part(
    'low_belt_pouches_chains',
    'Pouches and brass chains',
    const LowWaistCut(
      belt: LowBelt(
        LowBeltKind.leather,
        high: 0.042,
        buckle: LowBeltBuckle.western,
      ),
      pouches: true,
      swags: [
        LowSwag(LowLinks.cable, from: 22, to: 120, sag: 0.13),
        LowSwag(LowLinks.ball, from: 26, to: 112, sag: 0.19, thick: 0.003),
      ],
    ),
    const {_belt: 0xFF5A3420, _belt2: 0xFF7A4A2A, _metal: 0xFFD0A050},
    const [
      Colorway('Black and copper', {
        _belt: 0xFF201E22,
        _belt2: 0xFF34323A,
        _metal: 0xFFC87848,
      }),
      Colorway('Wine and gold', {
        _belt: 0xFF5A1426,
        _belt2: 0xFF7A2438,
        _metal: 0xFFE6B740,
      }),
      Colorway('Sage and steel', {
        _belt: 0xFF4E5E46,
        _belt2: 0xFF6E7E60,
        _metal: 0xFFB8BEC8,
      }),
    ],
    const {_belt: 'Belt', _belt2: 'Pouches', _metal: 'Buckle and chains'},
  ),
  _part(
    'low_belt_big_buckle',
    'Wide belt, big square buckle',
    const LowWaistCut(
      belt: LowBelt(
        LowBeltKind.leather,
        high: 0.056,
        buckle: LowBeltBuckle.square,
      ),
    ),
    const {_belt: 0xFF1E1C20, _metal: 0xFFE0B04A},
    const [
      Colorway('Tan and steel', {_belt: 0xFFB07A42, _metal: 0xFFB8BEC8}),
      Colorway('Red and white', {_belt: 0xFFC8202E, _metal: 0xFFF4F4F4}),
      Colorway('Mint and copper', {_belt: 0xFF9AE0C8, _metal: 0xFFC87848}),
    ],
    const {_belt: 'Belt', _metal: 'Buckle'},
  ),
];
