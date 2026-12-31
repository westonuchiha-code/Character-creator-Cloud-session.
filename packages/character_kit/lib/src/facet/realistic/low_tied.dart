// The low-poly figures' shirts tied round the waist and bum bags, from the
// owner's photos.
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

const _belt = ColorChannel.belt, _belt2 = ColorChannel.belt2;
const _line = ColorChannel.beltMetal;
const _bag = ColorChannel.bag, _bag2 = ColorChannel.bag2;
const _zip = ColorChannel.bagMetal;

final lowTied = <LowPart>[
  LowPart(
    id: 'low_waist_flannel',
    slot: PartSlot.waist,
    label: 'Flannel tied round the waist',
    cut: const LowTiedCut(),
    paint: const LowGearPaint(),
    own: const {_belt: 0xFFC98298, _belt2: 0xFF1D1A22, _line: 0xFFE8E2EC},
    names: const {_belt: 'Flannel', _belt2: 'Bands', _line: 'Lines'},
    colorways: const [
      Colorway('Charcoal', {
        _belt: 0xFF77777E, _belt2: 0xFF17171B, _line: 0xFFF1F1F4, //
      }),
      Colorway('Lagoon', {
        _belt: 0xFF1C8C94, _belt2: 0xFF123C5C, _line: 0xFFF7D65A, //
      }),
      Colorway('Ember', {
        _belt: 0xFFD8452B, _belt2: 0xFF3B1420, _line: 0xFFFFC23D, //
      }),
      Colorway('Grape soda', {
        _belt: 0xFF8A4CC0, _belt2: 0xFF3A1C66, _line: 0xFF8CF0B4, //
      }),
    ],
  ),
  LowPart(
    id: 'low_waist_checked_shirt',
    slot: PartSlot.waist,
    label: 'Checked shirt tied round the waist',
    cut: const LowTiedCut(length: 0.31, squares: true),
    paint: const LowGearPaint(),
    own: const {_belt: 0xFFF0EEE9, _belt2: 0xFF1B1B20},
    names: const {_belt: 'Shirt', _belt2: 'Checks'},
    colorways: const [
      Colorway('Red and navy', {_belt: 0xFFD6303A, _belt2: 0xFF17204A}),
      Colorway('Lime and violet', {_belt: 0xFFB9E23C, _belt2: 0xFF4C2A8C}),
      Colorway('Sky and rust', {_belt: 0xFF8CCBEA, _belt2: 0xFF9C4320}),
    ],
  ),
  LowPart(
    id: 'low_waist_bum_bag',
    slot: PartSlot.waist,
    label: 'Shiny bum bag',
    cut: const LowBumBagCut(),
    paint: const LowGearPaint(),
    own: const {
      _bag: 0xFF9A5CE6, _bag2: 0xFF7FD6F2, _belt: 0xFF1B1B20, //
      _zip: 0xFFD3D7DD,
    },
    names: const {_bag: 'Bag', _bag2: 'Shine', _belt: 'Strap', _zip: 'Zips'},
    colorways: const [
      Colorway('Tangerine and pink', {
        _bag: 0xFFFF7A2A, _bag2: 0xFFFF5FA8, //
        _belt: 0xFF2A2150, _zip: 0xFFE6B740,
      }),
      Colorway('Oil slick', {
        _bag: 0xFF23242E, _bag2: 0xFF2FA88F, //
        _belt: 0xFF17171B, _zip: 0xFF7D828C,
      }),
      Colorway('Lime and teal', {
        _bag: 0xFFB9E23C, _bag2: 0xFF1FA6A0, //
        _belt: 0xFF143B4A, _zip: 0xFFD3D7DD,
      }),
    ],
  ),
  LowPart(
    id: 'low_waist_satchel',
    slot: PartSlot.waist,
    label: 'Leather satchel over the shoulder',
    cut: const LowSatchelCut(),
    paint: const LowGearPaint(),
    own: const {
      _bag: 0xFF6E3F24, _bag2: 0xFF82502E, _belt: 0xFF52301C, //
      _zip: 0xFFC9A050,
    },
    names: const {_bag: 'Bag', _bag2: 'Flap', _belt: 'Strap', _zip: 'Buckle'},
    colorways: const [
      Colorway('Cherry and pink', {
        _bag: 0xFFA81E3A, _bag2: 0xFFF58AB8, //
        _belt: 0xFF6A1024, _zip: 0xFFE6B740,
      }),
      Colorway('Teal and orange', {
        _bag: 0xFF157A80, _bag2: 0xFFFF9A3A, //
        _belt: 0xFF0B4A50, _zip: 0xFFD3D7DD,
      }),
      Colorway('Black and lime', {
        _bag: 0xFF26252B, _bag2: 0xFFB8E23C, //
        _belt: 0xFF17171B, _zip: 0xFFD3D7DD,
      }),
    ],
  ),
];
