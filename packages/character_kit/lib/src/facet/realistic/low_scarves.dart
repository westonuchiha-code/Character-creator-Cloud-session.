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
    label: 'Knitted scarf, under the top',
    cut: const LowScarfCut(),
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
];
