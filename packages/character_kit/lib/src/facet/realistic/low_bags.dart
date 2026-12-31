// The low-poly figures' backpacks and bags, from the owner's photos: a slot
// of their own, so a belt can be worn with any of them.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

final lowBags = <LowPart>[
  LowPart(
    id: 'low_bag_mini',
    slot: PartSlot.back,
    label: 'Mini backpack, leather flap',
    cut: const LowBackpackCut(
      LowBagBody(0.23, 0.25, 0.095, round: 0.35),
      drop: 0.07,
      strap: 0.014,
    ),
    paint: const LowBagPaint(
      LowBagStuff.suede,
      flap: 0.55,
      buckles: 1,
      base: 0.84,
      strap: LowBagStrap.leather,
    ),
    own: const {
      ColorChannel.pack: 0xFF26242A,
      ColorChannel.pack2: 0xFF6A3E24,
      ColorChannel.packStrap: 0xFF4A2A18,
      ColorChannel.packMetal: 0xFFE0B040,
    },
    names: const {
      ColorChannel.pack: 'Bag',
      ColorChannel.pack2: 'Flap and base',
      ColorChannel.packStrap: 'Straps',
      ColorChannel.packMetal: 'Metal',
    },
    colorways: const [
      Colorway('Green and tan', {
        ColorChannel.pack: 0xFF3A7A4A,
        ColorChannel.pack2: 0xFFC89A5A,
        ColorChannel.packStrap: 0xFF8A5A2E,
        ColorChannel.packMetal: 0xFFE0B040,
      }),
      Colorway('Coral and cream', {
        ColorChannel.pack: 0xFFFF7A6A,
        ColorChannel.pack2: 0xFFFFF0D8,
        ColorChannel.packStrap: 0xFFE8C8A0,
        ColorChannel.packMetal: 0xFFD8DCE4,
      }),
      Colorway('Violet and mustard', {
        ColorChannel.pack: 0xFF5A34A0,
        ColorChannel.pack2: 0xFFF0B83A,
        ColorChannel.packStrap: 0xFF3A1E6A,
        ColorChannel.packMetal: 0xFFF4F4F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_bag_mini_plaid',
    slot: PartSlot.back,
    label: 'Mini backpack, plaid',
    cut: const LowBackpackCut(
      LowBagBody(0.23, 0.25, 0.095, round: 0.35),
      drop: 0.07,
      strap: 0.014,
    ),
    paint: const LowBagPaint(
      LowBagStuff.plaid,
      flap: 0.55,
      buckles: 1,
      strap: LowBagStrap.leather,
    ),
    own: const {
      ColorChannel.pack: 0xFFC82A32,
      ColorChannel.pack2: 0xFF1E2A54,
      ColorChannel.packStrap: 0xFF26242A,
      ColorChannel.packMetal: 0xFFE0B040,
    },
    names: const {
      ColorChannel.pack: 'Bag',
      ColorChannel.pack2: 'Bands',
      ColorChannel.packStrap: 'Straps and thin lines',
      ColorChannel.packMetal: 'Metal',
    },
    colorways: const [
      Colorway('Lime and purple', {
        ColorChannel.pack: 0xFFB8E23C,
        ColorChannel.pack2: 0xFF5A34A0,
        ColorChannel.packStrap: 0xFF2A1E4A,
        ColorChannel.packMetal: 0xFFD8DCE4,
      }),
      Colorway('Sky and brown', {
        ColorChannel.pack: 0xFF8AC8F0,
        ColorChannel.pack2: 0xFF6A4028,
        ColorChannel.packStrap: 0xFF3A2418,
        ColorChannel.packMetal: 0xFFE0B040,
      }),
      Colorway('Pink and black', {
        ColorChannel.pack: 0xFFFF8AB8,
        ColorChannel.pack2: 0xFF2A2A30,
        ColorChannel.packStrap: 0xFF1E1D22,
        ColorChannel.packMetal: 0xFFF4F4F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_bag_clear',
    slot: PartSlot.back,
    label: 'Clear plastic backpack',
    cut: const LowBackpackCut(
      LowBagBody(
        0.28,
        0.36,
        0.11,
        round: 0.7,
        pockets: [LowPocket(0, 0.72, 0.52, 0.92, 0.95, 1.28)],
      ),
      drop: 0.06,
    ),
    paint: const LowBagPaint(LowBagStuff.clear, zip: 0.16, lid: false),
    own: const {
      ColorChannel.pack: 0xFFDCECF4,
      ColorChannel.pack2: 0xFFFF5AA8,
      ColorChannel.packStrap: 0xFFFF5AA8,
      ColorChannel.packMetal: 0xFFF4F4F0,
    },
    names: const {
      ColorChannel.pack: 'Clear plastic',
      ColorChannel.pack2: 'Edges',
      ColorChannel.packStrap: 'Straps',
      ColorChannel.packMetal: 'Zips',
    },
    colorways: const [
      Colorway('Lime tint', {
        ColorChannel.pack: 0xFFD0F08A,
        ColorChannel.pack2: 0xFF2A8A4A,
        ColorChannel.packStrap: 0xFF2A8A4A,
        ColorChannel.packMetal: 0xFFF4F4F0,
      }),
      Colorway('Smoke and orange', {
        ColorChannel.pack: 0xFF8A8E9A,
        ColorChannel.pack2: 0xFFFF7A2A,
        ColorChannel.packStrap: 0xFF26262B,
        ColorChannel.packMetal: 0xFFD8DCE4,
      }),
      Colorway('Purple tint', {
        ColorChannel.pack: 0xFFC8A8F8,
        ColorChannel.pack2: 0xFF3AD0C8,
        ColorChannel.packStrap: 0xFF3AD0C8,
        ColorChannel.packMetal: 0xFFF4F4F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_bag_cord',
    slot: PartSlot.back,
    label: 'Corduroy backpack, front pocket',
    cut: const LowBackpackCut(
      LowBagBody(
        0.29,
        0.38,
        0.12,
        round: 0.75,
        pockets: [LowPocket(0, 0.74, 0.46, 0.84, 0.95, 1.36)],
      ),
      drop: 0.055,
    ),
    paint: const LowBagPaint(
      LowBagStuff.cord,
      zip: 0.16,
      base: 0.86,
      lid: false,
    ),
    own: const {
      ColorChannel.pack: 0xFFC89A5A,
      ColorChannel.pack2: 0xFF6A4028,
      ColorChannel.packStrap: 0xFF8A5A34,
      ColorChannel.packMetal: 0xFFE0B040,
    },
    names: const {
      ColorChannel.pack: 'Bag',
      ColorChannel.pack2: 'Base',
      ColorChannel.packStrap: 'Straps',
      ColorChannel.packMetal: 'Zips',
    },
    colorways: const [
      Colorway('Teal and orange', {
        ColorChannel.pack: 0xFF1A7A80,
        ColorChannel.pack2: 0xFFF0702A,
        ColorChannel.packStrap: 0xFF0F4A50,
        ColorChannel.packMetal: 0xFFE8E8EC,
      }),
      Colorway('Raspberry and cream', {
        ColorChannel.pack: 0xFFC82A5A,
        ColorChannel.pack2: 0xFFFFF0D8,
        ColorChannel.packStrap: 0xFF7A1434,
        ColorChannel.packMetal: 0xFFE0B040,
      }),
      Colorway('Olive and lilac', {
        ColorChannel.pack: 0xFF6A7A34,
        ColorChannel.pack2: 0xFFC0A8F0,
        ColorChannel.packStrap: 0xFF3E4A1E,
        ColorChannel.packMetal: 0xFFE8E8EC,
      }),
    ],
  ),
  LowPart(
    id: 'low_bag_rucksack',
    slot: PartSlot.back,
    label: 'Rucksack, two buckled pockets',
    cut: const LowBackpackCut(
      LowBagBody(
        0.3,
        0.4,
        0.13,
        round: 0.4,
        pockets: [
          LowPocket(-0.5, 0.42, 0.55, 0.92, 0.95, 1.38),
          LowPocket(0.5, 0.42, 0.55, 0.92, 0.95, 1.38),
        ],
      ),
      drop: 0.05,
    ),
    paint: const LowBagPaint(LowBagStuff.nylon, flap: 0.46, buckles: 2),
    own: const {
      ColorChannel.pack: 0xFF22305A,
      ColorChannel.pack2: 0xFF2E3E70,
      ColorChannel.packStrap: 0xFF16203E,
      ColorChannel.packMetal: 0xFFC8CCD4,
    },
    names: const {
      ColorChannel.pack: 'Bag',
      ColorChannel.pack2: 'Flap',
      ColorChannel.packStrap: 'Straps',
      ColorChannel.packMetal: 'Metal',
    },
    colorways: const [
      Colorway('Black and lime', {
        ColorChannel.pack: 0xFF26262B,
        ColorChannel.pack2: 0xFFB8F02E,
        ColorChannel.packStrap: 0xFF16161A,
        ColorChannel.packMetal: 0xFFD8DCE4,
      }),
      Colorway('Orange and violet', {
        ColorChannel.pack: 0xFFFF7A2A,
        ColorChannel.pack2: 0xFF5A34A0,
        ColorChannel.packStrap: 0xFF3A1E6A,
        ColorChannel.packMetal: 0xFFF4F4F0,
      }),
      Colorway('Mint and red', {
        ColorChannel.pack: 0xFF9AE8CC,
        ColorChannel.pack2: 0xFFD8303A,
        ColorChannel.packStrap: 0xFFD8303A,
        ColorChannel.packMetal: 0xFFF4F4F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_bag_hiking',
    slot: PartSlot.back,
    label: 'Old hiking pack, side pouches',
    cut: const LowBackpackCut(
      LowBagBody(
        0.31,
        0.43,
        0.15,
        round: 0.6,
        pockets: [
          LowPocket(0, 0.66, 0.6, 0.9, 0.95, 1.35),
          LowPocket(-1.12, 0.2, 0.42, 0.84, 0.05, 0.86),
          LowPocket(1.12, 0.2, 0.42, 0.84, 0.05, 0.86),
        ],
      ),
      drop: 0.03,
      strap: 0.022,
    ),
    paint: const LowBagPaint(
      LowBagStuff.canvas,
      flap: 0.3,
      base: 0.9,
      across: 1,
      buckles: 2,
      strap: LowBagStrap.leather,
    ),
    own: const {
      ColorChannel.pack: 0xFF5A6A3A,
      ColorChannel.pack2: 0xFF7A4A28,
      ColorChannel.packStrap: 0xFF6A3E20,
      ColorChannel.packMetal: 0xFFD8DCE4,
    },
    names: const {
      ColorChannel.pack: 'Bag',
      ColorChannel.pack2: 'Flap and leather',
      ColorChannel.packStrap: 'Straps',
      ColorChannel.packMetal: 'Metal',
    },
    colorways: const [
      Colorway('Rust and navy', {
        ColorChannel.pack: 0xFFC0562A,
        ColorChannel.pack2: 0xFF22305A,
        ColorChannel.packStrap: 0xFF22305A,
        ColorChannel.packMetal: 0xFFE0B040,
      }),
      Colorway('Sand and turquoise', {
        ColorChannel.pack: 0xFFD8C08A,
        ColorChannel.pack2: 0xFF1F9A98,
        ColorChannel.packStrap: 0xFF6A4A32,
        ColorChannel.packMetal: 0xFFE8E8EC,
      }),
      Colorway('Plum and gold', {
        ColorChannel.pack: 0xFF6A2A5A,
        ColorChannel.pack2: 0xFFE0A83A,
        ColorChannel.packStrap: 0xFF3A1430,
        ColorChannel.packMetal: 0xFFE0B040,
      }),
    ],
  ),
  LowPart(
    id: 'low_bag_school',
    slot: PartSlot.back,
    label: 'Stiff school bag with a flap',
    cut: const LowBackpackCut(
      LowBagBody(0.29, 0.3, 0.13, round: 0),
      drop: 0.07,
      strap: 0.017,
    ),
    paint: const LowBagPaint(
      LowBagStuff.leather,
      flap: 0.8,
      buckles: 1,
      strap: LowBagStrap.leather,
    ),
    own: const {
      ColorChannel.pack: 0xFFA81E2A,
      ColorChannel.pack2: 0xFFB8242E,
      ColorChannel.packStrap: 0xFF6A1018,
      ColorChannel.packMetal: 0xFFE8E8EC,
    },
    names: const {
      ColorChannel.pack: 'Bag',
      ColorChannel.pack2: 'Flap',
      ColorChannel.packStrap: 'Straps',
      ColorChannel.packMetal: 'Metal',
    },
    colorways: const [
      Colorway('Sky and navy', {
        ColorChannel.pack: 0xFF5AB0E8,
        ColorChannel.pack2: 0xFF6ABCF0,
        ColorChannel.packStrap: 0xFF22305A,
        ColorChannel.packMetal: 0xFFE8E8EC,
      }),
      Colorway('Black', {
        ColorChannel.pack: 0xFF26242A,
        ColorChannel.pack2: 0xFF302E36,
        ColorChannel.packStrap: 0xFF1A181C,
        ColorChannel.packMetal: 0xFFE0B040,
      }),
      Colorway('Mint and brown', {
        ColorChannel.pack: 0xFF8AE0C0,
        ColorChannel.pack2: 0xFF9AECCC,
        ColorChannel.packStrap: 0xFF6A4028,
        ColorChannel.packMetal: 0xFFE0B040,
      }),
    ],
  ),
  LowPart(
    id: 'low_bag_fringed',
    slot: PartSlot.back,
    label: 'Fringed suede bag over the shoulder',
    cut: const LowSlungBagCut(
      LowBagBody(0.25, 0.19, 0.055, round: 0.3),
      strap: 0.01,
      fringe: 0.15,
    ),
    paint: const LowBagPaint(
      LowBagStuff.suede,
      flap: 0.62,
      clasp: true,
      strap: LowBagStrap.leather,
    ),
    own: const {
      ColorChannel.pack: 0xFF9A5A2E,
      ColorChannel.pack2: 0xFFB06A38,
      ColorChannel.packStrap: 0xFF7A4422,
      ColorChannel.packMetal: 0xFFC8CCD4,
    },
    names: const {
      ColorChannel.pack: 'Bag',
      ColorChannel.pack2: 'Flap and fringe',
      ColorChannel.packStrap: 'Straps',
      ColorChannel.packMetal: 'Clasp',
    },
    colorways: const [
      Colorway('Turquoise and cream', {
        ColorChannel.pack: 0xFF1F9A98,
        ColorChannel.pack2: 0xFFFFF0D8,
        ColorChannel.packStrap: 0xFF12605E,
        ColorChannel.packMetal: 0xFFE0B040,
      }),
      Colorway('Black and red', {
        ColorChannel.pack: 0xFF26242A,
        ColorChannel.pack2: 0xFFC8202E,
        ColorChannel.packStrap: 0xFF1A181C,
        ColorChannel.packMetal: 0xFFD8DCE4,
      }),
      Colorway('Pink and plum', {
        ColorChannel.pack: 0xFFF08AB0,
        ColorChannel.pack2: 0xFF6A2A5A,
        ColorChannel.packStrap: 0xFF6A2A5A,
        ColorChannel.packMetal: 0xFFE0B040,
      }),
    ],
  ),
  LowPart(
    id: 'low_bag_chain',
    slot: PartSlot.back,
    label: 'Small quilted bag on a chain',
    cut: const LowSlungBagCut(
      LowBagBody(0.19, 0.125, 0.05, round: 0.2),
      drop: 0.045,
      strap: 0.007,
    ),
    paint: const LowBagPaint(
      LowBagStuff.quilted,
      flap: 0.6,
      clasp: true,
      strap: LowBagStrap.chain,
    ),
    own: const {
      ColorChannel.pack: 0xFF26242A,
      ColorChannel.packMetal: 0xFFE0B040,
    },
    names: const {
      ColorChannel.pack: 'Bag',
      ColorChannel.packMetal: 'Chain and clasp',
    },
    colorways: const [
      Colorway('Red and silver', {
        ColorChannel.pack: 0xFFD0202E,
        ColorChannel.packMetal: 0xFFD8DCE4,
      }),
      Colorway('Butter and gold', {
        ColorChannel.pack: 0xFFFFE48A,
        ColorChannel.packMetal: 0xFFD8A030,
      }),
      Colorway('Lilac and silver', {
        ColorChannel.pack: 0xFFB89AF0,
        ColorChannel.packMetal: 0xFFE0E4EC,
      }),
    ],
  ),
  LowPart(
    id: 'low_bag_holdall',
    slot: PartSlot.back,
    label: 'Holdall, camouflage',
    cut: const LowSlungBagCut(
      LowBagBody(0.44, 0.22, 0.19, round: 0.55),
      drop: 0.05,
      strap: 0.018,
    ),
    paint: const LowBagPaint(LowBagStuff.camo, zip: 0.14),
    own: const {
      ColorChannel.pack: 0xFFA8A078,
      ColorChannel.pack2: 0xFF5A6A3A,
      ColorChannel.packStrap: 0xFF4A3A2A,
      ColorChannel.packMetal: 0xFFC8CCD4,
    },
    names: const {
      ColorChannel.pack: 'Bag',
      ColorChannel.pack2: 'Second colour',
      ColorChannel.packStrap: 'Third colour and strap',
      ColorChannel.packMetal: 'Zip',
    },
    colorways: const [
      Colorway('Snow', {
        ColorChannel.pack: 0xFFE8ECF0,
        ColorChannel.pack2: 0xFFA0AAB8,
        ColorChannel.packStrap: 0xFF4A5468,
        ColorChannel.packMetal: 0xFF26262B,
      }),
      Colorway('Sunset', {
        ColorChannel.pack: 0xFFFFB05A,
        ColorChannel.pack2: 0xFFF0506A,
        ColorChannel.packStrap: 0xFF5A2A6A,
        ColorChannel.packMetal: 0xFFF4F4F0,
      }),
      Colorway('Lagoon', {
        ColorChannel.pack: 0xFF5AC8D0,
        ColorChannel.pack2: 0xFF1A7A98,
        ColorChannel.packStrap: 0xFF16305A,
        ColorChannel.packMetal: 0xFFF4F4F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_bag_clutch',
    slot: PartSlot.back,
    label: 'Beaded clutch in the hand',
    cut: const LowClutchCut(LowBagBody(0.2, 0.115, 0.03, round: 0.1)),
    paint: const LowBagPaint(LowBagStuff.beads, zip: 0.1),
    own: const {
      ColorChannel.pack: 0xFFF4E8D0,
      ColorChannel.pack2: 0xFFE0A840,
      ColorChannel.packMetal: 0xFFE0B040,
      ColorChannel.packStrap: 0xFFC89A4A,
    },
    names: const {
      ColorChannel.pack: 'Bag',
      ColorChannel.pack2: 'Rings',
      ColorChannel.packMetal: 'Zip',
      ColorChannel.packStrap: 'Edge of the zip',
    },
    colorways: const [
      Colorway('Teal and coral', {
        ColorChannel.pack: 0xFF1A8A8A,
        ColorChannel.pack2: 0xFFFF8A6A,
        ColorChannel.packMetal: 0xFFE0B040,
        ColorChannel.packStrap: 0xFF0F4A4A,
      }),
      Colorway('Black and silver', {
        ColorChannel.pack: 0xFF26242A,
        ColorChannel.pack2: 0xFFD8DCE4,
        ColorChannel.packMetal: 0xFFD8DCE4,
        ColorChannel.packStrap: 0xFF4A4A52,
      }),
      Colorway('Pink and red', {
        ColorChannel.pack: 0xFFF9A8C4,
        ColorChannel.pack2: 0xFFD0283A,
        ColorChannel.packMetal: 0xFFF4F4F0,
        ColorChannel.packStrap: 0xFF8A1E3A,
      }),
    ],
  ),
];
