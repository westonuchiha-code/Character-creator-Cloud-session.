// The low-poly figures' necklaces, earrings and what is on their wrists,
// from the owner's photos. Each goes over any clothes.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

const _neck = ColorChannel.necklace, _pend = ColorChannel.pendant;
const _ear = ColorChannel.earring, _ear2 = ColorChannel.earring2;
const _earMetal = ColorChannel.earMetal;
const _wrist = ColorChannel.wrist, _wrist2 = ColorChannel.wrist2;
const _wristMetal = ColorChannel.wristMetal;
const _silver = 0xFFD3D7DD, _gold = 0xFFE6B740, _rose = 0xFFE39C86;
const _steel = 0xFF7D828C;

LowPart _part(
  PartSlot slot,
  String id,
  String label,
  LowGearCut cut,
  Map<String, int> own,
  List<Colorway> colorways, {
  Map<String, String> names = const {},
  LowCuffStuff stuff = LowCuffStuff.metal,
}) => LowPart(
  id: id,
  slot: slot,
  label: label,
  cut: cut,
  paint: LowGearPaint(stuff),
  own: own,
  names: names,
  colorways: colorways,
);

const _metals = [
  Colorway('Gold', {_neck: _gold, _pend: _gold}),
  Colorway('Rose gold and silver', {_neck: _rose, _pend: _silver}),
  Colorway('Dark steel and gold', {_neck: _steel, _pend: _gold}),
];

final lowJewellery = <LowPart>[
  _part(
    PartSlot.neck,
    'low_neck_dog_tags',
    'Dog tags and a long chain',
    const LowNecklaceCut([
      LowChain(
        LowLinks.ball,
        drop: 0.165,
        sag: 1.35,
        thick: 0.0023,
        pendant: LowPendant.tag,
        size: (0.027, 0.047),
      ),
      LowChain(LowLinks.cable, wide: 0.075, drop: 0.3, sag: 1.4, thick: 0.003),
    ]),
    const {_neck: _silver, _pend: _silver},
    _metals,
    names: const {_neck: 'Chains', _pend: 'Tag'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_flower_cord',
    'Flower on a cord',
    const LowNecklaceCut([
      LowChain(
        LowLinks.cord,
        drop: 0.075,
        sag: 1.5,
        thick: 0.0017,
        pendant: LowPendant.flower,
        size: (0.052, 0.068),
      ),
    ]),
    const {
      _neck: 0xFF1E1A1A,
      _pend: 0xFFB9C3F2,
      ColorChannel.metal: 0xFF4F9A4A,
    },
    const [
      Colorway('Tangerine', {
        _neck: 0xFF3A2414, _pend: 0xFFFF8A2A, ColorChannel.metal: 0xFF7A3FB0, //
      }),
      Colorway('Hot pink', {
        _neck: 0xFF1E1A1A, _pend: 0xFFFF5BA8, ColorChannel.metal: 0xFF2FB0A0, //
      }),
      Colorway('Lemon', {
        _neck: 0xFF2C4A7A, _pend: 0xFFF6E24A, ColorChannel.metal: 0xFFE0442E, //
      }),
    ],
    names: const {_neck: 'Cord', _pend: 'Petals', ColorChannel.metal: 'Bead'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_cross',
    'Cross on a ball chain',
    const LowNecklaceCut([
      LowChain(
        LowLinks.ball,
        drop: 0.12,
        sag: 1.6,
        thick: 0.0024,
        pendant: LowPendant.cross,
        size: (0.03, 0.044),
      ),
    ]),
    const {_neck: _silver, _pend: _silver},
    _metals,
    names: const {_neck: 'Chain', _pend: 'Cross'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_cross_drop',
    'Big cross and a drop chain',
    const LowNecklaceCut([
      LowChain(
        LowLinks.cable,
        drop: 0.15,
        sag: 1.5,
        thick: 0.0028,
        pendant: LowPendant.bigCross,
        size: (0.05, 0.072),
        second: true,
      ),
      LowChain(
        LowLinks.spaced,
        wide: 0.074,
        drop: 0.2,
        sag: 1.3,
        thick: 0.0022,
        pendant: LowPendant.tail,
        size: (0.014, 0.12),
      ),
    ]),
    const {_neck: _gold, _pend: _gold},
    const [
      Colorway('Silver', {_neck: _silver, _pend: _silver}),
      Colorway('Silver and turquoise', {_neck: _silver, _pend: 0xFF2BB7AE}),
      Colorway('Gold and black', {_neck: _gold, _pend: 0xFF34343C}),
    ],
    names: const {_neck: 'Drop chain', _pend: 'Cross and its chain'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_curb_chains',
    'Two thick chains',
    const LowNecklaceCut([
      LowChain(LowLinks.curb, drop: 0.075, thick: 0.0044),
      LowChain(
        LowLinks.curb,
        wide: 0.08,
        drop: 0.155,
        sag: 1.9,
        thick: 0.0036,
        second: true,
      ),
    ]),
    const {_neck: _silver, _pend: _silver},
    _metals,
    names: const {_neck: 'Short chain', _pend: 'Long chain'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_orchid_choker',
    'Ribbon choker, big orchid',
    const LowNecklaceCut([
      LowChain.choker(
        LowLinks.ribbon,
        up: 0.04,
        thick: 0.007,
        pendant: LowPendant.orchid,
        size: (0.07, 0.066),
      ),
    ]),
    const {
      _neck: 0xFF1C1B20,
      _pend: 0xFFF4F0F6,
      ColorChannel.metal: 0xFFC8307A,
    },
    const [
      Colorway('Violet and lemon', {
        _neck: 0xFF3A1E6A, _pend: 0xFFA06AE8, ColorChannel.metal: 0xFFFFE04A, //
      }),
      Colorway('Coral and wine', {
        _neck: 0xFF5A1024, _pend: 0xFFFF8A72, ColorChannel.metal: 0xFF8A1434, //
      }),
      Colorway('Lime and black', {
        _neck: 0xFF26262B, _pend: 0xFFC8E86A, ColorChannel.metal: 0xFF7A2A5A, //
      }),
    ],
    names: const {_neck: 'Ribbon', _pend: 'Petals', ColorChannel.metal: 'Lip'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_choker_drop',
    'Choker and a drop',
    const LowNecklaceCut([
      LowChain.choker(
        LowLinks.ribbon,
        up: 0.046,
        thick: 0.0052,
        pendant: LowPendant.drop,
        size: (0.014, 0.024),
      ),
      LowChain(
        LowLinks.cable,
        drop: 0.06,
        sag: 1.8,
        thick: 0.002,
        pendant: LowPendant.drop,
        size: (0.016, 0.03),
        second: true,
      ),
    ]),
    const {_neck: 0xFF1C1B20, _pend: 0xFF8E1B2C},
    const [
      Colorway('Velvet plum and jade', {_neck: 0xFF4A1F4E, _pend: 0xFF3FBF8E}),
      Colorway('Electric blue and ice', {_neck: 0xFF2440C8, _pend: 0xFFBFE8F2}),
      Colorway('Red and gold', {_neck: 0xFFC22432, _pend: _gold}),
    ],
    names: const {_neck: 'Choker', _pend: 'Stones and chain'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_long_beads',
    'Long string of beads',
    const LowNecklaceCut([
      LowChain(
        LowLinks.beads,
        wide: 0.074,
        drop: 0.29,
        sag: 1.7,
        thick: 0.0042,
      ),
    ]),
    const {_neck: 0xFF9A3FE6},
    const [
      Colorway('Lime', {_neck: 0xFFA9E02A}),
      Colorway('Coral', {_neck: 0xFFFF6B52}),
      Colorway('Pearl', {_neck: 0xFFF1EBDD}),
    ],
    names: const {_neck: 'Beads'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_layered_fine',
    'Fine chains in layers',
    const LowNecklaceCut([
      LowChain(
        LowLinks.cable,
        drop: 0.07,
        sag: 1.7,
        thick: 0.0019,
        pendant: LowPendant.cross,
        size: (0.02, 0.03),
      ),
      LowChain(
        LowLinks.spaced,
        wide: 0.076,
        drop: 0.2,
        sag: 1.35,
        thick: 0.0027,
        pendant: LowPendant.tail,
        size: (0.014, 0.11),
        second: true,
      ),
    ]),
    const {_neck: _gold, _pend: _gold},
    const [
      Colorway('Silver', {_neck: _silver, _pend: _silver}),
      Colorway('Silver and rose', {_neck: _silver, _pend: _rose}),
      Colorway('Gold and jade', {_neck: _gold, _pend: 0xFF3FBF8E}),
    ],
    names: const {_neck: 'Short chain', _pend: 'Long chain'},
  ),
  // ------------------------------------------------------------ ears
  _part(
    PartSlot.ears,
    'low_ear_lightning',
    'Lightning bolts',
    const LowEarCut(LowEarring.bolt),
    const {_ear: 0xFF9A2FE0, _ear2: 0xFF17131C, _earMetal: _silver},
    const [
      Colorway('Yellow and navy', {_ear: 0xFFFFD91F, _ear2: 0xFF1B2A66}),
      Colorway('Pink and white', {_ear: 0xFFFF4FA0, _ear2: 0xFFF6F3F0}),
      Colorway('Aqua and black', {_ear: 0xFF25D3D6, _ear2: 0xFF17131C}),
    ],
    names: const {_ear: 'Bolt', _ear2: 'Outline', _earMetal: 'Hook'},
  ),
  _part(
    PartSlot.ears,
    'low_ear_chunky_hoops',
    'Chunky hoops',
    const LowEarCut(LowEarring.hoop),
    const {_earMetal: _gold},
    const [
      Colorway('Silver', {_earMetal: _silver}),
      Colorway('Rose gold', {_earMetal: _rose}),
      Colorway('Candy red', {_earMetal: 0xFFE0243A}),
    ],
    names: const {_earMetal: 'Hoops'},
  ),
  // ------------------------------------------------------------ wrists
  LowPart(
    id: 'low_gloves_leather',
    slot: PartSlot.wrists,
    label: 'Leather gloves',
    cut: const LowGloveCut(),
    paint: const LowGlovePaint(),
    own: const {_wrist: 0xFF24242A, _wrist2: 0xFF55555F},
    names: const {_wrist: 'Leather', _wrist2: 'Strap'},
    colorways: const [
      Colorway('Yellow and black', {_wrist: 0xFFF2C81E, _wrist2: 0xFF1C1C20}),
      Colorway('Cherry', {_wrist: 0xFFB81E34, _wrist2: 0xFFF6E8D8}),
      Colorway('Electric', {_wrist: 0xFF2A4AD8, _wrist2: 0xFFB8F03A}),
      Colorway('Tan', {_wrist: 0xFFB07A48, _wrist2: 0xFF5A3420}),
    ],
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_sweatbands',
    'Two sweatbands',
    const LowCuffCut([LowBand(1.55, 1.74, off: 0.005)]),
    const {_wrist: 0xFF9A3FE6},
    const [
      Colorway('Lime', {_wrist: 0xFFA9E02A}),
      Colorway('Tomato', {_wrist: 0xFFE8442E}),
      Colorway('White', {_wrist: 0xFFF1F0EC}),
    ],
    names: const {_wrist: 'Bands'},
    stuff: LowCuffStuff.terry,
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_bangles',
    'Stack of bangles',
    const LowCuffCut([
      LowBand(1.53, 1.58, off: 0.005, round: true, right: false),
      LowBand(1.6, 1.65, off: 0.005, round: true, right: false),
      LowBand(1.67, 1.72, off: 0.005, round: true, right: false),
    ]),
    const {_wristMetal: _silver, _wrist: 0xFFE9E6DE},
    const [
      Colorway('Gold and coral', {_wristMetal: _gold, _wrist: 0xFFFF6B52}),
      Colorway('Silver and cobalt', {_wristMetal: _silver, _wrist: 0xFF2C4FD0}),
      Colorway('Gold and lime', {_wristMetal: _gold, _wrist: 0xFFA9E02A}),
    ],
    names: const {_wristMetal: 'Metal bangles', _wrist: 'Middle bangle'},
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_gold_bracelets',
    'Fine bracelets, both wrists',
    const LowCuffCut([
      LowBand(1.6, 1.635, off: 0.0025, round: true),
      LowBand(1.67, 1.705, off: 0.0025, round: true),
    ]),
    const {_wristMetal: _gold},
    const [
      Colorway('Silver', {_wristMetal: _silver}),
      Colorway('Rose gold', {_wristMetal: _rose}),
      Colorway('Dark steel', {_wristMetal: _steel}),
    ],
    names: const {_wristMetal: 'Bracelets'},
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_spiked_cuff',
    'Spiked leather cuff',
    const LowCuffCut([
      LowBand(1.52, 1.74, off: 0.0035, right: false),
    ], spikes: true),
    const {_wrist: 0xFF1D1B1F, _wristMetal: _silver},
    const [
      Colorway('Blood red and steel', {
        _wrist: 0xFF9C1A26, _wristMetal: _steel, //
      }),
      Colorway('White and gold', {_wrist: 0xFFEDE9E2, _wristMetal: _gold}),
      Colorway('Violet and silver', {
        _wrist: 0xFF5A2A9A, _wristMetal: _silver, //
      }),
    ],
    names: const {_wrist: 'Leather', _wristMetal: 'Spikes'},
    stuff: LowCuffStuff.leather,
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_checked_warmers',
    'Checked arm warmers',
    const LowCuffCut([LowBand(1.2, 1.9, off: 0.003)]),
    const {_wrist: 0xFF17171B, _wrist2: 0xFFF1F0EC},
    const [
      Colorway('Pink and black', {_wrist: 0xFF17171B, _wrist2: 0xFFFF4FA0}),
      Colorway('Purple and lime', {_wrist: 0xFF4A1F7A, _wrist2: 0xFFB6E83A}),
      Colorway('Navy and orange', {_wrist: 0xFF1B2A66, _wrist2: 0xFFFF8A2A}),
    ],
    names: const {_wrist: 'Dark checks', _wrist2: 'Light checks'},
    stuff: LowCuffStuff.checks,
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_bandana',
    'Bandana tied on the wrist',
    const LowCuffCut([
      LowBand(1.55, 1.72, off: 0.006, right: false),
    ], tied: true),
    const {_wrist: 0xFF1D1D22, _wrist2: 0xFFEDEBE6},
    const [
      Colorway('Red', {_wrist: 0xFFC21F2E, _wrist2: 0xFFF6EFE6}),
      Colorway('Turquoise and yellow', {
        _wrist: 0xFF1597A0, _wrist2: 0xFFFFDE4A, //
      }),
      Colorway('Pink and maroon', {_wrist: 0xFFFF9CC4, _wrist2: 0xFF7A1636}),
    ],
    names: const {_wrist: 'Cloth', _wrist2: 'Print'},
    stuff: LowCuffStuff.print,
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_wrap',
    'Bandage round one arm',
    const LowCuffCut([LowBand(1.42, 1.97, off: 0.004, left: false)]),
    const {ColorChannel.wrist: 0xFFF2F0EA},
    const [
      Colorway('Black', {ColorChannel.wrist: 0xFF26252B}),
      Colorway('Red', {ColorChannel.wrist: 0xFFC8202E}),
      Colorway('Neon yellow', {ColorChannel.wrist: 0xFFE0F03C}),
    ],
    names: const {ColorChannel.wrist: 'Bandage'},
    stuff: LowCuffStuff.wrap,
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_fishnet',
    'Fishnet arm warmers',
    const LowCuffCut([LowBand(1.12, 1.96, off: 0.002)]),
    const {ColorChannel.wrist: 0xFF1F1F23},
    const [
      Colorway('Neon pink', {ColorChannel.wrist: 0xFFFF4FA3}),
      Colorway('White', {ColorChannel.wrist: 0xFFF4F4F2}),
      Colorway('Lime', {ColorChannel.wrist: 0xFFB8F02E}),
    ],
    names: const {ColorChannel.wrist: 'Net'},
    stuff: LowCuffStuff.net,
  ),
  _part(
    PartSlot.neck,
    'low_neck_spiked_collar',
    'Spiked collar',
    const LowNecklaceCut([LowChain.choker(LowLinks.spikes, thick: 0.017)]),
    const {_neck: 0xFF1C1B1F, _pend: 0xFFD3D7DD},
    const [
      Colorway('Red and gold', {_neck: 0xFFA81C28, _pend: 0xFFE6B740}),
      Colorway('White and steel', {_neck: 0xFFEFECE6, _pend: 0xFF7D828C}),
      Colorway('Violet and silver', {_neck: 0xFF5A2A9A, _pend: 0xFFD3D7DD}),
    ],
    names: const {_neck: 'Leather', _pend: 'Spikes'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_studded_choker',
    'Studded choker',
    const LowNecklaceCut([LowChain.choker(LowLinks.studs, thick: 0.0095)]),
    const {_neck: 0xFF1C1B1F, _pend: 0xFFD3D7DD},
    const [
      Colorway('Red and gold', {_neck: 0xFFA81C28, _pend: 0xFFE6B740}),
      Colorway('White and steel', {_neck: 0xFFEFECE6, _pend: 0xFF7D828C}),
      Colorway('Violet and silver', {_neck: 0xFF5A2A9A, _pend: 0xFFD3D7DD}),
    ],
    names: const {_neck: 'Leather', _pend: 'Studs'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_ring_collar',
    'Leather collar, ring',
    const LowNecklaceCut([
      LowChain.choker(
        LowLinks.strap,
        thick: 0.009,
        pendant: LowPendant.ring,
        size: (0.034, 0.034),
      ),
    ]),
    const {_neck: 0xFF1C1B1F, _pend: 0xFFD3D7DD},
    const [
      Colorway('Red and gold', {_neck: 0xFFA81C28, _pend: 0xFFE6B740}),
      Colorway('White and steel', {_neck: 0xFFEFECE6, _pend: 0xFF7D828C}),
      Colorway('Violet and silver', {_neck: 0xFF5A2A9A, _pend: 0xFFD3D7DD}),
    ],
    names: const {_neck: 'Leather', _pend: 'Ring'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_padlock',
    'Padlock on a heavy chain',
    const LowNecklaceCut([
      LowChain(
        LowLinks.curb,
        drop: 0.06,
        sag: 1.7,
        thick: 0.006,
        pendant: LowPendant.padlock,
        size: (0.032, 0.046),
      ),
    ]),
    const {_neck: 0xFFD3D7DD, _pend: 0xFFC9A24A},
    const [
      Colorway('Gold', {_neck: 0xFFE6B740, _pend: 0xFFE6B740}),
      Colorway('Black and gold', {_neck: 0xFF3A3A42, _pend: 0xFFE6B740}),
      Colorway('Rose and steel', {_neck: 0xFFE39C86, _pend: 0xFF7D828C}),
    ],
    names: const {_neck: 'Chain', _pend: 'Padlock'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_chain_heap',
    'Three chains and a cross',
    const LowNecklaceCut([
      LowChain(LowLinks.curb, drop: 0.055, sag: 1.7, thick: 0.0052),
      LowChain(LowLinks.ball, wide: 0.074, drop: 0.13, sag: 1.5, thick: 0.0026),
      LowChain(
        LowLinks.cable,
        wide: 0.078,
        drop: 0.21,
        sag: 1.4,
        thick: 0.0036,
        pendant: LowPendant.bigCross,
        size: (0.044, 0.066),
        second: true,
      ),
    ]),
    const {_neck: 0xFFD3D7DD, _pend: 0xFFD3D7DD},
    const [
      Colorway('Gold', {_neck: 0xFFE6B740, _pend: 0xFFE6B740}),
      Colorway('Black and gold', {_neck: 0xFF3A3A42, _pend: 0xFFE6B740}),
      Colorway('Rose and steel', {_neck: 0xFFE39C86, _pend: 0xFF7D828C}),
    ],
    names: const {_neck: 'Upper chains', _pend: 'Long chain and cross'},
  ),
  _part(
    PartSlot.neck,
    'low_neck_key',
    'Brass key on a ribbon',
    const LowNecklaceCut([
      LowChain.choker(
        LowLinks.ribbon,
        thick: 0.0075,
        pendant: LowPendant.key,
        size: (0.026, 0.056),
      ),
    ]),
    const {_neck: 0xFF4A2430, _pend: 0xFFC9A24A},
    const [
      Colorway('Teal and copper', {_neck: 0xFF12605E, _pend: 0xFFC87A48}),
      Colorway('Cream and steel', {_neck: 0xFFF0E6D0, _pend: 0xFF7D828C}),
      Colorway('Black and silver', {_neck: 0xFF1E1C22, _pend: 0xFFD3D7DD}),
    ],
    names: const {_neck: 'Ribbon', _pend: 'Key'},
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_studded_cuffs',
    'Studded cuffs, both wrists',
    const LowCuffCut([LowBand(1.5, 1.8, off: 0.004)]),
    const {_wrist: 0xFF1D1B1F, _wristMetal: 0xFFD3D7DD},
    const [
      Colorway('Red and gold', {_wrist: 0xFF9C1A26, _wristMetal: 0xFFE6B740}),
      Colorway('White and steel', {
        _wrist: 0xFFEDE9E2,
        _wristMetal: 0xFF7D828C,
      }),
      Colorway('Cobalt and silver', {
        _wrist: 0xFF2443B8,
        _wristMetal: 0xFFD3D7DD,
      }),
    ],
    names: const {_wrist: 'Leather', _wristMetal: 'Studs'},
    stuff: LowCuffStuff.pyramids,
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_striped_warmers',
    'Striped arm warmers',
    const LowCuffCut([LowBand(1.14, 1.94, off: 0.003)]),
    const {_wrist: 0xFF1C1C22, _wrist2: 0xFFD0283A},
    const [
      Colorway('Violet and lime', {_wrist: 0xFF4A1F7A, _wrist2: 0xFFB6E83A}),
      Colorway('White and sky', {_wrist: 0xFFF4F4F2, _wrist2: 0xFF5AB0E8}),
      Colorway('Rust and cream', {_wrist: 0xFFB0522E, _wrist2: 0xFFFFF0D2}),
    ],
    names: const {_wrist: 'First stripe', _wrist2: 'Second stripe'},
    stuff: LowCuffStuff.hoops,
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_arm_guard',
    'Brass arm guard, one arm',
    const LowCuffCut([LowBand(1.16, 1.86, off: 0.006, right: false)]),
    const {_wrist: 0xFF4A2E1E, _wristMetal: 0xFFC99A48},
    const [
      Colorway('Steel on black', {_wrist: 0xFF1E1D22, _wristMetal: 0xFFB8BEC8}),
      Colorway('Copper on green', {
        _wrist: 0xFF24462E,
        _wristMetal: 0xFFC87848,
      }),
      Colorway('Gold on wine', {_wrist: 0xFF5A1426, _wristMetal: 0xFFE8BE50}),
    ],
    names: const {_wrist: 'Leather', _wristMetal: 'Plates'},
    stuff: LowCuffStuff.plates,
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_lace',
    'Lace arm warmers',
    const LowCuffCut([LowBand(1.3, 1.97, off: 0.002)]),
    const {_wrist: 0xFF1C1B20},
    const [
      Colorway('Cream', {_wrist: 0xFFF6EEDC}),
      Colorway('Wine', {_wrist: 0xFF7A1C34}),
      Colorway('Teal', {_wrist: 0xFF127A78}),
    ],
    names: const {_wrist: 'Lace'},
    stuff: LowCuffStuff.lace,
  ),
  _part(
    PartSlot.wrists,
    'low_wrist_buckled',
    'Buckled arm warmers',
    const LowCuffCut([LowBand(1.14, 1.96, off: 0.006)]),
    const {_wrist: 0xFF1E1D22, _wrist2: 0xFF34323A, _wristMetal: 0xFFD3D7DD},
    const [
      Colorway('Red straps', {
        _wrist: 0xFF1E1D22,
        _wrist2: 0xFFB01C2A,
        _wristMetal: 0xFFE8ECF2,
      }),
      Colorway('Sand and brass', {
        _wrist: 0xFFD8C098,
        _wrist2: 0xFF7A4A2A,
        _wristMetal: 0xFFE0B04A,
      }),
      Colorway('Lilac', {
        _wrist: 0xFFC0A8F0,
        _wrist2: 0xFF4A2A8A,
        _wristMetal: 0xFFF0F2F8,
      }),
    ],
    names: const {_wrist: 'Cloth', _wrist2: 'Straps', _wristMetal: 'Buckles'},
    stuff: LowCuffStuff.buckled,
  ),
  _part(
    PartSlot.neck,
    'low_neck_daisy',
    'Choker, one big daisy',
    const LowNecklaceCut([
      LowChain.choker(
        LowLinks.ribbon,
        thick: 0.006,
        pendant: LowPendant.flower,
        size: (0.044, 0.044),
      ),
    ]),
    const {
      _neck: 0xFFFF6AB0,
      _pend: 0xFF7AE83A,
      ColorChannel.metal: 0xFFFFE24A,
    },
    const [
      Colorway('White on black', {
        _neck: 0xFF1E1C20,
        _pend: 0xFFFFFFFF,
        ColorChannel.metal: 0xFFF0B030,
      }),
      Colorway('Sun on sky', {
        _neck: 0xFF4AB8F0,
        _pend: 0xFFFFD83A,
        ColorChannel.metal: 0xFF2A5AC0,
      }),
      Colorway('Violet on lime', {
        _neck: 0xFFB8F03C,
        _pend: 0xFF7A3AD0,
        ColorChannel.metal: 0xFFFFFFFF,
      }),
    ],
    names: const {_neck: 'Ribbon', _pend: 'Flower', ColorChannel.metal: 'Bead'},
  ),
];
