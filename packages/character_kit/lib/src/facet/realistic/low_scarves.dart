// The low-poly figures' scarves, from the owner's photos. Each comes two
// ways: over whatever top or jacket is worn, and tucked in under it.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

final lowScarves = <LowPart>[
  LowPart(
    id: 'low_scarf_knit',
    slot: PartSlot.neck,
    label: 'Knitted scarf',
    cut: const LowScarfCut(ends: [0.36, 0.27]),
    paint: const LowScarfPaint(LowScarfStuff.knit),
    own: const {
      ColorChannel.necklace: 0xFFC8382E,
      ColorChannel.pendant: 0xFFC8382E,
    },
    names: const {
      ColorChannel.necklace: 'Scarf',
      ColorChannel.pendant: 'Fringe',
    },
    colorways: const [
      Colorway('Mustard and teal', {
        ColorChannel.necklace: 0xFFE0A82E,
        ColorChannel.pendant: 0xFF1A7A80,
      }),
      Colorway('Lilac', {
        ColorChannel.necklace: 0xFFB89AE8,
        ColorChannel.pendant: 0xFF8A6AD0,
      }),
      Colorway('Forest and cream', {
        ColorChannel.necklace: 0xFF1F5A3C,
        ColorChannel.pendant: 0xFFF4E8D0,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_knit_under',
    slot: PartSlot.neck,
    label: 'Knitted scarf, tucked in under the top',
    cut: const LowScarfCut(under: true, thick: 0.017),
    paint: const LowScarfPaint(LowScarfStuff.knit),
    own: const {
      ColorChannel.necklace: 0xFFC8382E,
      ColorChannel.pendant: 0xFFC8382E,
    },
    names: const {
      ColorChannel.necklace: 'Scarf',
      ColorChannel.pendant: 'Fringe',
    },
    colorways: const [
      Colorway('Mustard and teal', {
        ColorChannel.necklace: 0xFFE0A82E,
        ColorChannel.pendant: 0xFF1A7A80,
      }),
      Colorway('Lilac', {
        ColorChannel.necklace: 0xFFB89AE8,
        ColorChannel.pendant: 0xFF8A6AD0,
      }),
      Colorway('Forest and cream', {
        ColorChannel.necklace: 0xFF1F5A3C,
        ColorChannel.pendant: 0xFFF4E8D0,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_stripes',
    slot: PartSlot.neck,
    label: 'Striped scarf',
    cut: const LowScarfCut(ends: [0.42, 0.34]),
    paint: const LowScarfPaint(LowScarfStuff.stripes),
    own: const {
      ColorChannel.necklace: 0xFFF2EAD8,
      ColorChannel.pendant: 0xFF2A6AB8,
      ColorChannel.metal: 0xFFE8582E,
    },
    names: const {
      ColorChannel.necklace: 'First stripe',
      ColorChannel.pendant: 'Second stripe',
      ColorChannel.metal: 'Third stripe and fringe',
    },
    colorways: const [
      Colorway('Lemon, violet and black', {
        ColorChannel.necklace: 0xFFF4E04A,
        ColorChannel.pendant: 0xFF6A3AC0,
        ColorChannel.metal: 0xFF26262B,
      }),
      Colorway('Mint, coral and navy', {
        ColorChannel.necklace: 0xFFB8F0D8,
        ColorChannel.pendant: 0xFFFF7A62,
        ColorChannel.metal: 0xFF1E2A5A,
      }),
      Colorway('Pink, red and sky', {
        ColorChannel.necklace: 0xFFFFB0CC,
        ColorChannel.pendant: 0xFFC8202E,
        ColorChannel.metal: 0xFF5AB8F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_stripes_under',
    slot: PartSlot.neck,
    label: 'Striped scarf, tucked in under the top',
    cut: const LowScarfCut(under: true, thick: 0.017),
    paint: const LowScarfPaint(LowScarfStuff.stripes),
    own: const {
      ColorChannel.necklace: 0xFFF2EAD8,
      ColorChannel.pendant: 0xFF2A6AB8,
      ColorChannel.metal: 0xFFE8582E,
    },
    names: const {
      ColorChannel.necklace: 'First stripe',
      ColorChannel.pendant: 'Second stripe',
      ColorChannel.metal: 'Third stripe and fringe',
    },
    colorways: const [
      Colorway('Lemon, violet and black', {
        ColorChannel.necklace: 0xFFF4E04A,
        ColorChannel.pendant: 0xFF6A3AC0,
        ColorChannel.metal: 0xFF26262B,
      }),
      Colorway('Mint, coral and navy', {
        ColorChannel.necklace: 0xFFB8F0D8,
        ColorChannel.pendant: 0xFFFF7A62,
        ColorChannel.metal: 0xFF1E2A5A,
      }),
      Colorway('Pink, red and sky', {
        ColorChannel.necklace: 0xFFFFB0CC,
        ColorChannel.pendant: 0xFFC8202E,
        ColorChannel.metal: 0xFF5AB8F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_plaid',
    slot: PartSlot.neck,
    label: 'Plaid scarf, fringed',
    cut: const LowScarfCut(ends: [0.32, 0.38], wide: 0.092, thick: 0.027),
    paint: const LowScarfPaint(LowScarfStuff.plaid),
    own: const {
      ColorChannel.necklace: 0xFFC89A5A,
      ColorChannel.pendant: 0xFF5A2A1C,
      ColorChannel.metal: 0xFFF4EEE0,
    },
    names: const {
      ColorChannel.necklace: 'Ground',
      ColorChannel.pendant: 'Checks',
      ColorChannel.metal: 'Lines and fringe',
    },
    colorways: const [
      Colorway('Teal and orange', {
        ColorChannel.necklace: 0xFF1A8088,
        ColorChannel.pendant: 0xFF0E3A48,
        ColorChannel.metal: 0xFFFF9A3A,
      }),
      Colorway('Rose and plum', {
        ColorChannel.necklace: 0xFFF08AA8,
        ColorChannel.pendant: 0xFF5A1A48,
        ColorChannel.metal: 0xFFFFF0C0,
      }),
      Colorway('Lime and ink', {
        ColorChannel.necklace: 0xFFA8D83A,
        ColorChannel.pendant: 0xFF26304A,
        ColorChannel.metal: 0xFFF4F4F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_plaid_under',
    slot: PartSlot.neck,
    label: 'Plaid scarf, fringed, tucked in under the top',
    cut: const LowScarfCut(under: true, thick: 0.017),
    paint: const LowScarfPaint(LowScarfStuff.plaid),
    own: const {
      ColorChannel.necklace: 0xFFC89A5A,
      ColorChannel.pendant: 0xFF5A2A1C,
      ColorChannel.metal: 0xFFF4EEE0,
    },
    names: const {
      ColorChannel.necklace: 'Ground',
      ColorChannel.pendant: 'Checks',
      ColorChannel.metal: 'Lines and fringe',
    },
    colorways: const [
      Colorway('Teal and orange', {
        ColorChannel.necklace: 0xFF1A8088,
        ColorChannel.pendant: 0xFF0E3A48,
        ColorChannel.metal: 0xFFFF9A3A,
      }),
      Colorway('Rose and plum', {
        ColorChannel.necklace: 0xFFF08AA8,
        ColorChannel.pendant: 0xFF5A1A48,
        ColorChannel.metal: 0xFFFFF0C0,
      }),
      Colorway('Lime and ink', {
        ColorChannel.necklace: 0xFFA8D83A,
        ColorChannel.pendant: 0xFF26304A,
        ColorChannel.metal: 0xFFF4F4F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_pattern',
    slot: PartSlot.neck,
    label: 'Patterned winter scarf',
    cut: const LowScarfCut(ends: [0.4, 0.31], wide: 0.084),
    paint: const LowScarfPaint(LowScarfStuff.winter),
    own: const {
      ColorChannel.necklace: 0xFF24406A,
      ColorChannel.pendant: 0xFFF4EEE0,
      ColorChannel.metal: 0xFFC8382E,
    },
    names: const {
      ColorChannel.necklace: 'Ground',
      ColorChannel.pendant: 'Pattern',
      ColorChannel.metal: 'Rows between and fringe',
    },
    colorways: const [
      Colorway('Berry and mint', {
        ColorChannel.necklace: 0xFF8A1E4A,
        ColorChannel.pendant: 0xFFB8F0DC,
        ColorChannel.metal: 0xFFF8C84A,
      }),
      Colorway('Moss and cream', {
        ColorChannel.necklace: 0xFF3E5A32,
        ColorChannel.pendant: 0xFFF4E8C8,
        ColorChannel.metal: 0xFFE8783A,
      }),
      Colorway('Violet and sky', {
        ColorChannel.necklace: 0xFF4A2A8A,
        ColorChannel.pendant: 0xFF8AD8FA,
        ColorChannel.metal: 0xFFFF8AB0,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_pattern_under',
    slot: PartSlot.neck,
    label: 'Patterned winter scarf, tucked in under the top',
    cut: const LowScarfCut(under: true, thick: 0.017),
    paint: const LowScarfPaint(LowScarfStuff.winter),
    own: const {
      ColorChannel.necklace: 0xFF24406A,
      ColorChannel.pendant: 0xFFF4EEE0,
      ColorChannel.metal: 0xFFC8382E,
    },
    names: const {
      ColorChannel.necklace: 'Ground',
      ColorChannel.pendant: 'Pattern',
      ColorChannel.metal: 'Rows between and fringe',
    },
    colorways: const [
      Colorway('Berry and mint', {
        ColorChannel.necklace: 0xFF8A1E4A,
        ColorChannel.pendant: 0xFFB8F0DC,
        ColorChannel.metal: 0xFFF8C84A,
      }),
      Colorway('Moss and cream', {
        ColorChannel.necklace: 0xFF3E5A32,
        ColorChannel.pendant: 0xFFF4E8C8,
        ColorChannel.metal: 0xFFE8783A,
      }),
      Colorway('Violet and sky', {
        ColorChannel.necklace: 0xFF4A2A8A,
        ColorChannel.pendant: 0xFF8AD8FA,
        ColorChannel.metal: 0xFFFF8AB0,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_fluffy',
    slot: PartSlot.neck,
    label: 'Fluffy scarf',
    cut: const LowScarfCut(
      ends: [0.27, 0.33],
      thick: 0.032,
      high: 0.08,
      wide: 0.09,
    ),
    paint: const LowScarfPaint(LowScarfStuff.fluffy, fringe: false),
    own: const {
      ColorChannel.necklace: 0xFF8A8A94,
      ColorChannel.pendant: 0xFFE8E8F0,
    },
    names: const {
      ColorChannel.necklace: 'Fluff',
      ColorChannel.pendant: 'Its light ends',
    },
    colorways: const [
      Colorway('Hot pink', {
        ColorChannel.necklace: 0xFFE83A8A,
        ColorChannel.pendant: 0xFFFFC0DC,
      }),
      Colorway('Butter', {
        ColorChannel.necklace: 0xFFE8C860,
        ColorChannel.pendant: 0xFFFFF6D0,
      }),
      Colorway('Sea green', {
        ColorChannel.necklace: 0xFF1E9A8A,
        ColorChannel.pendant: 0xFFB0F4E0,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_fluffy_under',
    slot: PartSlot.neck,
    label: 'Fluffy scarf, tucked in under the top',
    cut: const LowScarfCut(under: true, thick: 0.017),
    paint: const LowScarfPaint(LowScarfStuff.fluffy, fringe: false),
    own: const {
      ColorChannel.necklace: 0xFF8A8A94,
      ColorChannel.pendant: 0xFFE8E8F0,
    },
    names: const {
      ColorChannel.necklace: 'Fluff',
      ColorChannel.pendant: 'Its light ends',
    },
    colorways: const [
      Colorway('Hot pink', {
        ColorChannel.necklace: 0xFFE83A8A,
        ColorChannel.pendant: 0xFFFFC0DC,
      }),
      Colorway('Butter', {
        ColorChannel.necklace: 0xFFE8C860,
        ColorChannel.pendant: 0xFFFFF6D0,
      }),
      Colorway('Sea green', {
        ColorChannel.necklace: 0xFF1E9A8A,
        ColorChannel.pendant: 0xFFB0F4E0,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_silk',
    slot: PartSlot.neck,
    label: 'Small silk scarf, tied in front',
    cut: const LowScarfCut(
      ends: [0.1, 0.13],
      thick: 0.013,
      high: 0.052,
      wide: 0.055,
      knot: true,
    ),
    paint: const LowScarfPaint(LowScarfStuff.bands, fringe: false),
    own: const {
      ColorChannel.necklace: 0xFFC8203A,
      ColorChannel.pendant: 0xFFF8E0A0,
      ColorChannel.metal: 0xFF26204A,
    },
    names: const {
      ColorChannel.necklace: 'Silk',
      ColorChannel.pendant: 'Bands',
      ColorChannel.metal: 'Thin lines',
    },
    colorways: const [
      Colorway('Turquoise and peach', {
        ColorChannel.necklace: 0xFF18A0A8,
        ColorChannel.pendant: 0xFFFFC8A0,
        ColorChannel.metal: 0xFF0E3A5A,
      }),
      Colorway('Violet and lime', {
        ColorChannel.necklace: 0xFF6A3AB8,
        ColorChannel.pendant: 0xFFC8F04A,
        ColorChannel.metal: 0xFFF4F0FF,
      }),
      Colorway('Ink and rose', {
        ColorChannel.necklace: 0xFF22243A,
        ColorChannel.pendant: 0xFFFF8AA8,
        ColorChannel.metal: 0xFFF8E8C8,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_silk_under',
    slot: PartSlot.neck,
    label: 'Small silk scarf, tied in front, tucked in under the top',
    cut: const LowScarfCut(under: true, thick: 0.011, high: 0.06),
    paint: const LowScarfPaint(LowScarfStuff.bands, fringe: false),
    own: const {
      ColorChannel.necklace: 0xFFC8203A,
      ColorChannel.pendant: 0xFFF8E0A0,
      ColorChannel.metal: 0xFF26204A,
    },
    names: const {
      ColorChannel.necklace: 'Silk',
      ColorChannel.pendant: 'Bands',
      ColorChannel.metal: 'Thin lines',
    },
    colorways: const [
      Colorway('Turquoise and peach', {
        ColorChannel.necklace: 0xFF18A0A8,
        ColorChannel.pendant: 0xFFFFC8A0,
        ColorChannel.metal: 0xFF0E3A5A,
      }),
      Colorway('Violet and lime', {
        ColorChannel.necklace: 0xFF6A3AB8,
        ColorChannel.pendant: 0xFFC8F04A,
        ColorChannel.metal: 0xFFF4F0FF,
      }),
      Colorway('Ink and rose', {
        ColorChannel.necklace: 0xFF22243A,
        ColorChannel.pendant: 0xFFFF8AA8,
        ColorChannel.metal: 0xFFF8E8C8,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_bandana',
    slot: PartSlot.neck,
    label: 'Bandana, point in front',
    cut: const LowScarfCut(point: 0.19, thick: 0.014, high: 0.056),
    paint: const LowScarfPaint(LowScarfStuff.silk, fringe: false),
    own: const {
      ColorChannel.necklace: 0xFF2A2A32,
      ColorChannel.pendant: 0xFFF4F0E8,
      ColorChannel.metal: 0xFFF4F0E8,
    },
    names: const {
      ColorChannel.necklace: 'Cloth',
      ColorChannel.pendant: 'Drops',
      ColorChannel.metal: 'Dots',
    },
    colorways: const [
      Colorway('Red and white', {
        ColorChannel.necklace: 0xFFC81E2E,
        ColorChannel.pendant: 0xFFFFF4EC,
        ColorChannel.metal: 0xFFFFF4EC,
      }),
      Colorway('Orange and navy', {
        ColorChannel.necklace: 0xFFF07A28,
        ColorChannel.pendant: 0xFF1E2A5A,
        ColorChannel.metal: 0xFFFFF0D0,
      }),
      Colorway('Lilac and violet', {
        ColorChannel.necklace: 0xFFB8A0F0,
        ColorChannel.pendant: 0xFF5A2AA0,
        ColorChannel.metal: 0xFFFFFFFF,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_bandana_under',
    slot: PartSlot.neck,
    label: 'Bandana, point in front, tucked in under the top',
    cut: const LowScarfCut(under: true, thick: 0.011, high: 0.06),
    paint: const LowScarfPaint(LowScarfStuff.silk, fringe: false),
    own: const {
      ColorChannel.necklace: 0xFF2A2A32,
      ColorChannel.pendant: 0xFFF4F0E8,
      ColorChannel.metal: 0xFFF4F0E8,
    },
    names: const {
      ColorChannel.necklace: 'Cloth',
      ColorChannel.pendant: 'Drops',
      ColorChannel.metal: 'Dots',
    },
    colorways: const [
      Colorway('Red and white', {
        ColorChannel.necklace: 0xFFC81E2E,
        ColorChannel.pendant: 0xFFFFF4EC,
        ColorChannel.metal: 0xFFFFF4EC,
      }),
      Colorway('Orange and navy', {
        ColorChannel.necklace: 0xFFF07A28,
        ColorChannel.pendant: 0xFF1E2A5A,
        ColorChannel.metal: 0xFFFFF0D0,
      }),
      Colorway('Lilac and violet', {
        ColorChannel.necklace: 0xFFB8A0F0,
        ColorChannel.pendant: 0xFF5A2AA0,
        ColorChannel.metal: 0xFFFFFFFF,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_dots',
    slot: PartSlot.neck,
    label: 'Neck scarf, dots, point in front',
    cut: const LowScarfCut(point: 0.14, thick: 0.013, high: 0.052),
    paint: const LowScarfPaint(LowScarfStuff.dots, fringe: false),
    own: const {
      ColorChannel.necklace: 0xFFF4C82E,
      ColorChannel.pendant: 0xFFC82E2E,
    },
    names: const {ColorChannel.necklace: 'Cloth', ColorChannel.pendant: 'Dots'},
    colorways: const [
      Colorway('Navy and white', {
        ColorChannel.necklace: 0xFF1E2A5A,
        ColorChannel.pendant: 0xFFF4F4F8,
      }),
      Colorway('Mint and coral', {
        ColorChannel.necklace: 0xFFA8F0D0,
        ColorChannel.pendant: 0xFFFF6A5A,
      }),
      Colorway('Black and pink', {
        ColorChannel.necklace: 0xFF26262B,
        ColorChannel.pendant: 0xFFFF7AB8,
      }),
    ],
  ),
  LowPart(
    id: 'low_scarf_dots_under',
    slot: PartSlot.neck,
    label: 'Neck scarf, dots, point in front, tucked in under the top',
    cut: const LowScarfCut(under: true, thick: 0.011, high: 0.06),
    paint: const LowScarfPaint(LowScarfStuff.dots, fringe: false),
    own: const {
      ColorChannel.necklace: 0xFFF4C82E,
      ColorChannel.pendant: 0xFFC82E2E,
    },
    names: const {ColorChannel.necklace: 'Cloth', ColorChannel.pendant: 'Dots'},
    colorways: const [
      Colorway('Navy and white', {
        ColorChannel.necklace: 0xFF1E2A5A,
        ColorChannel.pendant: 0xFFF4F4F8,
      }),
      Colorway('Mint and coral', {
        ColorChannel.necklace: 0xFFA8F0D0,
        ColorChannel.pendant: 0xFFFF6A5A,
      }),
      Colorway('Black and pink', {
        ColorChannel.necklace: 0xFF26262B,
        ColorChannel.pendant: 0xFFFF7AB8,
      }),
    ],
  ),
];
