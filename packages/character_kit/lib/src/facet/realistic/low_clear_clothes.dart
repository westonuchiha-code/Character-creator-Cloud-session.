// Clear plastic clothes for the low-poly figures, from the owner's photos:
// film with its own tint over what is worn beneath it
// (`ps2_film_paint.dart`). Every one has a layer of its own under it, and
// none is longer than the hips; a dress is a top and a short skirt.
import '../parts.dart';
import 'low_hats.dart' show lowHat;
import 'low_parts.dart';
import 'low_skirt.dart';
import 'low_tops.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

const _top = ColorChannel.top, _accent = ColorChannel.accent;
const _trim = ColorChannel.trim, _under = ColorChannel.under;
const _outer = ColorChannel.outer;
const _bottom = ColorChannel.bottom, _second = ColorChannel.bottomTrim;
const _third = ColorChannel.bottomMetal;

const _wide = <double>[
  -0.45, 0.078, -0.2, 0.06, 0, 0.05, 0.12, 0.046, 0.2, 0.05, //
];

final lowClearClothes = <LowPart>[
  lowTop(
    'low_clear_biker',
    'Clear biker jacket over a checked shirt',
    const LowTop(
      neck: LowNeck.collar,
      end: -0.3,
      ease: 0.022,
      box: 0.6,
      sleeve: 2,
      wide: 0.024,
      gap: _wide,
    ),
    const LowTopLook(
      beneath: LowBeneath(
        LowTop(
          neck: LowNeck.open,
          end: 0.05,
          ease: 0.008,
          box: 0.25,
          sleeve: 0.7,
          wide: 0.01,
        ),
        LowTopLook(
          cloth: LowTopCloth.cotton,
          line: LowTopLine.vee,
          weave: LowTopWeave.gingham,
          at: 0.024,
          folds: 0.6,
        ),
        {
          ColorChannel.top: ColorChannel.under,
          ColorChannel.accent: ColorChannel.outer,
        },
      ),
      cloth: LowTopCloth.shiny,
      ring: _top,
      sewn: {LowTopSewn.zip, LowTopSewn.lapels},
      trims: {
        LowTopTrim.clear,
        LowTopTrim.whiteEdge,
        LowTopTrim.slantZips,
        LowTopTrim.frosted,
      },
      over: LowInner(
        neck: 0.13,
        end: LowInnerEnd.hips,
        weave: LowTopWeave.gingham,
        at: 0.03,
        sleeves: 0.7,
      ),
    ),
    const {
      _top: 0xFF5AA0F0,
      _accent: 0xFF2F6FD0,
      _under: 0xFFF4F4F2,
      _outer: 0xFF262A52,
    },
    const {
      _top: 'Plastic',
      _accent: 'Edges',
      _under: 'Shirt under it',
      _outer: 'Its checks',
    },
    const [
      Colorway('Hot pink', {
        _top: 0xFFFF3AA0,
        _accent: 0xFFE0107A,
        _under: 0xFF2A1A2A,
        _outer: 0xFF6A1A44,
      }),
      Colorway('Lime', {
        _top: 0xFFB8F03C,
        _accent: 0xFF5AA81E,
        _under: 0xFFFFFFFF,
        _outer: 0xFF1E5A3A,
      }),
      Colorway('Smoke', {
        _top: 0xFF8A8E98,
        _accent: 0xFF2A2A30,
        _under: 0xFFF2E8D8,
        _outer: 0xFFC8402E,
      }),
    ],
  ),
  lowTop(
    'low_clear_popper',
    'Cropped clear jacket over a ribbed vest',
    const LowTop(
      neck: LowNeck.mock,
      end: -0.35,
      ease: 0.026,
      box: 0.7,
      sleeve: 2,
      wide: 0.026,
    ),
    const LowTopLook(
      beneath: LowBeneath(
        LowTop(neck: LowNeck.open, sleeve: 0, end: 0.1, ease: 0.005, box: 0.1),
        LowTopLook(
          cloth: LowTopCloth.ribbed,
          line: LowTopLine.tank,
          folds: 0.4,
        ),
      ),
      cloth: LowTopCloth.shiny,
      ring: _top,
      trims: {LowTopTrim.clear, LowTopTrim.welded, LowTopTrim.poppers},
      over: LowInner(
        neck: 0.055,
        round: 1.3,
        end: LowInnerEnd.hips,
        tank: true,
      ),
    ),
    const {
      _top: 0xFFF0F4F6,
      _accent: 0xFFFFFFFF,
      _trim: 0xFFA8ACB4,
      _under: 0xFFDCD0BE,
    },
    const {
      _top: 'Plastic',
      _accent: 'Edges and seams',
      _trim: 'Studs',
      _under: 'Vest under it',
    },
    const [
      Colorway('Amber', {
        _top: 0xFFFFB62E,
        _accent: 0xFFFFE08A,
        _trim: 0xFFFFFFFF,
        _under: 0xFF8ABCE8,
      }),
      Colorway('Violet', {
        _top: 0xFFA070F0,
        _accent: 0xFFD8C0FF,
        _trim: 0xFFE8E8F0,
        _under: 0xFF1E1C24,
      }),
      Colorway('Aqua', {
        _top: 0xFF5AE0E0,
        _accent: 0xFFE0FFFF,
        _trim: 0xFFF08A2E,
        _under: 0xFFF2F0EA,
      }),
    ],
  ),
  lowTop(
    'low_clear_bound',
    'Clear hooded jacket, leather edges and pockets',
    const LowTop(
      neck: LowNeck.mock,
      hood: true,
      end: -0.45,
      ease: 0.036,
      box: 0.85,
      sleeve: 2,
      wide: 0.036,
      gap: _wide,
    ),
    const LowTopLook(
      beneath: LowBeneath(
        LowTop(neck: LowNeck.open, sleeve: 0, end: -1.0, ease: 0.005, box: 0.1),
        LowTopLook(
          cloth: LowTopCloth.ribbed,
          line: LowTopLine.tank,
          folds: 0.4,
        ),
      ),
      cloth: LowTopCloth.shiny,
      ring: _top,
      sewn: {LowTopSewn.zip},
      trims: {LowTopTrim.clear, LowTopTrim.whiteEdge, LowTopTrim.bigPockets},
      over: LowInner(
        neck: 0.045,
        round: 1.4,
        end: LowInnerEnd.chest,
        tank: true,
      ),
    ),
    const {
      _top: 0xFFF0F2F2,
      _accent: 0xFFA8602E,
      _trim: 0xFFE8C070,
      _under: 0xFFA83E22,
    },
    const {
      _top: 'Plastic',
      _accent: 'Leather',
      _trim: 'Studs',
      _under: 'Crop top under it',
    },
    const [
      Colorway('Black leather', {
        _top: 0xFFE8F0F6,
        _accent: 0xFF1E1C20,
        _trim: 0xFFD8DCE2,
        _under: 0xFF1E1C20,
      }),
      Colorway('Mint and white', {
        _top: 0xFFB0F0DC,
        _accent: 0xFFF6F4EE,
        _trim: 0xFFE8A83A,
        _under: 0xFF2A7A6A,
      }),
      Colorway('Rose and cherry', {
        _top: 0xFFFFC0D8,
        _accent: 0xFFA81E3A,
        _trim: 0xFFF0D080,
        _under: 0xFFF6EEF0,
      }),
    ],
  ),
  lowTop(
    'low_clear_bubble',
    'Bubble-wrap jacket over a white vest',
    const LowTop(
      neck: LowNeck.mock,
      end: 0.35,
      ease: 0.03,
      box: 0.85,
      sleeve: 2,
      wide: 0.03,
      gap: _wide,
    ),
    const LowTopLook(
      beneath: LowBeneath(
        LowTop(neck: LowNeck.open, sleeve: 0, end: 0.1, ease: 0.005, box: 0.1),
        LowTopLook(
          cloth: LowTopCloth.ribbed,
          line: LowTopLine.tank,
          folds: 0.4,
        ),
      ),
      cloth: LowTopCloth.shiny,
      ring: _top,
      trims: {LowTopTrim.clear, LowTopTrim.bubbles, LowTopTrim.welded},
      over: LowInner(neck: 0.075, round: 1.3, tank: true),
    ),
    const {_top: 0xFFEEF2F4, _accent: 0xFFFFFFFF, _under: 0xFFF6F5F1},
    const {
      _top: 'Plastic',
      _accent: 'Edges and seams',
      _under: 'Vest under it',
    },
    const [
      Colorway('Pink wrap', {
        _top: 0xFFFFA8CC,
        _accent: 0xFFFFFFFF,
        _under: 0xFF26242A,
      }),
      Colorway('Green wrap', {
        _top: 0xFFA8F0B0,
        _accent: 0xFFF0FFF0,
        _under: 0xFFF0E8D4,
      }),
      Colorway('Blue wrap', {
        _top: 0xFF8AC4F8,
        _accent: 0xFFF0F8FF,
        _under: 0xFFE8483A,
      }),
    ],
  ),
  lowTop(
    'low_clear_tee',
    'Clear tee, plain neck, over a vest',
    const LowTop(end: 0.25, ease: 0.032, box: 0.95, sleeve: 0.9, wide: 0.036),
    const LowTopLook(
      beneath: LowBeneath(
        LowTop(neck: LowNeck.open, sleeve: 0, end: 0.0, ease: 0.005, box: 0.1),
        LowTopLook(
          cloth: LowTopCloth.ribbed,
          line: LowTopLine.tank,
          folds: 0.4,
        ),
      ),
      cloth: LowTopCloth.shiny,
      ring: _accent,
      trims: {LowTopTrim.clear, LowTopTrim.welded},
      over: LowInner(neck: 0.07, round: 1.3, tank: true),
    ),
    const {_top: 0xFFF2F5F6, _accent: 0xFFFFFFFF, _under: 0xFF1E1D22},
    const {_top: 'Plastic', _accent: 'Neck and seams', _under: 'Vest under it'},
    const [
      Colorway('Orange', {
        _top: 0xFFFF8A3A,
        _accent: 0xFFFFF0E0,
        _under: 0xFFF4F2EC,
      }),
      Colorway('Pool blue', {
        _top: 0xFF4AC0F0,
        _accent: 0xFFFFFFFF,
        _under: 0xFFF4F2EC,
      }),
      Colorway('Smoke and lime', {
        _top: 0xFF7A7E88,
        _accent: 0xFFC0F040,
        _under: 0xFFF4F2EC,
      }),
    ],
  ),
  lowTop(
    'low_clear_mac',
    'Clear mac to the hips, wide lapels',
    const LowTop(
      neck: LowNeck.collar,
      end: 0.9,
      ease: 0.032,
      box: 0.85,
      sleeve: 2,
      wide: 0.03,
      gap: _wide,
    ),
    const LowTopLook(
      beneath: LowBeneath(
        LowTop(end: 0.1, ease: 0.008, box: 0.25, sleeve: 0.62, wide: 0.01),
        LowTopLook(folds: 0.6),
      ),
      cloth: LowTopCloth.shiny,
      ring: _top,
      sewn: {LowTopSewn.lapels},
      trims: {LowTopTrim.clear, LowTopTrim.whiteEdge},
      over: LowInner(neck: 0.1, end: LowInnerEnd.hips, sleeves: 0.7),
    ),
    const {_top: 0xFF3AE05A, _accent: 0xFF1EA03A, _under: 0xFFE8F0B0},
    const {_top: 'Plastic', _accent: 'Edges', _under: 'Top under it'},
    const [
      Colorway('Clear, white edges', {
        _top: 0xFFF0F4F6,
        _accent: 0xFFFFFFFF,
        _under: 0xFFF2F2F0,
      }),
      Colorway('Tea', {
        _top: 0xFFB07A3A,
        _accent: 0xFF6A3E1A,
        _under: 0xFFE8D4B0,
      }),
      Colorway('Yellow, black edges', {
        _top: 0xFFD8F02E,
        _accent: 0xFF1C1C20,
        _under: 0xFF3A6A2A,
      }),
    ],
  ),
  lowTop(
    'low_clear_dress_photos',
    'Clear dress top, instant photos in pockets',
    const LowTop(
      neck: LowNeck.open,
      end: -0.8,
      ease: 0.013,
      box: 0.35,
      sleeve: 0,
    ),
    const LowTopLook(
      beneath: LowBeneath(
        LowTop(neck: LowNeck.open, sleeve: 0, end: 0.0, ease: 0.005, box: 0.1),
        LowTopLook(
          cloth: LowTopCloth.ribbed,
          line: LowTopLine.tank,
          folds: 0.4,
        ),
      ),
      cloth: LowTopCloth.shiny,
      line: LowTopLine.high,
      trims: {LowTopTrim.clear, LowTopTrim.photos},
      over: LowInner(
        neck: 0.055,
        round: 1.3,
        end: LowInnerEnd.hips,
        tank: true,
      ),
    ),
    const {_top: 0xFFF0F4F6, _under: 0xFFD8C4A8},
    const {_top: 'Plastic', _under: 'Vest under it'},
    const [
      Colorway('Smoke', {_top: 0xFF7A7E88, _under: 0xFF26262C}),
      Colorway('Rose', {_top: 0xFFFFB0CC, _under: 0xFFF6F0F2}),
      Colorway('Lemon', {_top: 0xFFFFF08A, _under: 0xFFFFFFFF}),
    ],
  ),
  lowTop(
    'low_clear_dress_zip',
    'Sleeveless clear dress top, long zip',
    const LowTop(
      neck: LowNeck.mock,
      end: -0.8,
      ease: 0.016,
      box: 0.4,
      sleeve: 0,
    ),
    const LowTopLook(
      beneath: LowBeneath(
        LowTop(neck: LowNeck.open, sleeve: 0, end: -1.0, ease: 0.005, box: 0.1),
        LowTopLook(
          cloth: LowTopCloth.ribbed,
          line: LowTopLine.tank,
          folds: 0.4,
        ),
      ),
      cloth: LowTopCloth.shiny,
      sewn: {LowTopSewn.zip},
      line: LowTopLine.high,
      trims: {LowTopTrim.clear, LowTopTrim.welded},
      over: LowInner(
        neck: 0.045,
        round: 1.4,
        end: LowInnerEnd.chest,
        tank: true,
      ),
    ),
    const {_top: 0xFFF0F4F6, _accent: 0xFFFFFFFF, _under: 0xFF1E1D22},
    const {
      _top: 'Plastic',
      _accent: 'Edges and seams',
      _under: 'Crop top under it',
    },
    const [
      Colorway('Cherry', {
        _top: 0xFFF0304A,
        _accent: 0xFFFF9AA8,
        _under: 0xFF2A1016,
      }),
      Colorway('Sky', {
        _top: 0xFF7AC8FF,
        _accent: 0xFFE8F8FF,
        _under: 0xFFF4F4F0,
      }),
      Colorway('Acid', {
        _top: 0xFFD0F040,
        _accent: 0xFF5A7A1E,
        _under: 0xFF26262C,
      }),
    ],
  ),
  lowTop(
    'low_vinyl_dress_top',
    'Lined plastic dress top, round neck',
    const LowTop(
      neck: LowNeck.open,
      end: -0.8,
      ease: 0.014,
      box: 0.35,
      sleeve: 0.55,
      wide: 0.022,
    ),
    const LowTopLook(
      beneath: LowBeneath(
        LowTop(
          neck: LowNeck.open,
          end: -0.4,
          ease: 0.006,
          box: 0.2,
          sleeve: 0.5,
          wide: 0.01,
        ),
        LowTopLook(line: LowTopLine.scoop, folds: 0.4),
      ),
      cloth: LowTopCloth.shiny,
      line: LowTopLine.scoop,
      bound: 0.009,
      trims: {LowTopTrim.clear},
      over: LowInner(neck: 0.3, end: LowInnerEnd.hips, sleeves: 2),
    ),
    const {_top: 0xFFF8E0F0, _accent: 0xFFB88AC8, _under: 0xFFF0B4DC},
    const {_top: 'Plastic', _accent: 'Bound edges', _under: 'Lining'},
    const [
      Colorway('Red', {
        _top: 0xFFFFD0C8,
        _accent: 0xFF8A0E18,
        _under: 0xFFE02430,
      }),
      Colorway('Mint', {
        _top: 0xFFE0FFF0,
        _accent: 0xFF2A8A6A,
        _under: 0xFF8AE0BC,
      }),
      Colorway('Black and gold', {
        _top: 0xFFD8D8E0,
        _accent: 0xFFD8A83A,
        _under: 0xFF2A2A32,
      }),
    ],
  ),
  LowPart(
    id: 'low_clear_trousers',
    slot: PartSlot.bottom,
    label: 'Clear trousers over shorts',
    cut: LowBottomCut(LowLegCuts.straight, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(cloth: LowCloth.jersey, fade: 0, clear: true),
    ),
    own: const {_bottom: 0xFFEEF2F4, _second: 0xFFFFFFFF, _third: 0xFF1E1D22},
    names: const {
      _bottom: 'Plastic',
      _second: 'Seams',
      _third: 'Shorts under them',
    },
    colorways: const [
      Colorway('Pink', {
        _bottom: 0xFFFF5AA8,
        _second: 0xFFFFD0E4,
        _third: 0xFF2A1A24,
      }),
      Colorway('Smoke', {
        _bottom: 0xFF7A7E88,
        _second: 0xFFC8CCD4,
        _third: 0xFFF2F0EA,
      }),
      Colorway('Aqua', {
        _bottom: 0xFF5AD8E8,
        _second: 0xFFE8FFFF,
        _third: 0xFFF0603A,
      }),
    ],
  ),
  LowPart(
    id: 'low_clear_skirt',
    slot: PartSlot.bottom,
    label: 'Clear flared skirt, bound hem, over shorts',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.06, length: 0.33, flare: 0.3, soft: 0.012),
    ),
    paint: const LowSkirtPaint(
      clear: true,
      sewn: {LowSkirtSewn.zip, LowSkirtSewn.edge},
    ),
    own: const {_bottom: 0xFFF0F4F6, _second: 0xFF26262C, _third: 0xFFFFFFFF},
    names: const {
      _bottom: 'Plastic',
      _second: 'Shorts under it',
      _third: 'Hem and zip',
    },
    colorways: const [
      Colorway('Cherry', {
        _bottom: 0xFFF0304A,
        _second: 0xFF2A1016,
        _third: 0xFFFF9AA8,
      }),
      Colorway('Green', {
        _bottom: 0xFF3AE05A,
        _second: 0xFF1E3A66,
        _third: 0xFFD8FFD0,
      }),
      Colorway('Pink hem', {
        _bottom: 0xFFF6F0F4,
        _second: 0xFFF4F2EE,
        _third: 0xFFFF8AB8,
      }),
    ],
  ),
  LowPart(
    id: 'low_clear_skirt_photos',
    slot: PartSlot.bottom,
    label: 'Clear skirt, instant photos in pockets',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.06, length: 0.32, flare: 0.17, soft: 0.004),
    ),
    paint: const LowSkirtPaint(
      clear: true,
      sewn: {LowSkirtSewn.photos, LowSkirtSewn.edge},
    ),
    own: const {_bottom: 0xFFF0F4F6, _second: 0xFFD8C4A8, _third: 0xFFFFFFFF},
    names: const {
      _bottom: 'Plastic',
      _second: 'Shorts under it',
      _third: 'Hem',
    },
    colorways: const [
      Colorway('Smoke', {
        _bottom: 0xFF7A7E88,
        _second: 0xFF26262C,
        _third: 0xFF2A2A30,
      }),
      Colorway('Rose', {
        _bottom: 0xFFFFB0CC,
        _second: 0xFFF6F0F2,
        _third: 0xFFFF7AA8,
      }),
      Colorway('Lemon', {
        _bottom: 0xFFFFF08A,
        _second: 0xFFFFFFFF,
        _third: 0xFFF0B82E,
      }),
    ],
  ),
  LowPart(
    id: 'low_vinyl_skirt',
    slot: PartSlot.bottom,
    label: 'Lined plastic skirt',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.06, length: 0.31, flare: 0.14, soft: 0.005),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.jersey, fade: 0),
      sewn: {LowSkirtSewn.edge},
      shine: 1.2,
      folds: 0.7,
    ),
    own: const {_bottom: 0xFFF0B4DC},
    names: const {},
    colorways: const [
      Colorway('Red', {_bottom: 0xFFE02430}),
      Colorway('Mint', {_bottom: 0xFF8AE0BC}),
      Colorway('Black and gold', {_bottom: 0xFF2A2A32}),
    ],
  ),
  lowHat(
    'low_hat_clear_brim',
    'Clear rain hat, plain band',
    const LowHat(
      line: [0, 0.76, 45, 0.74, 90, 0.68, 135, 0.6, 180, 0.57],
      rows: [(0, 0.016), (0.55, 0.02), (1, 0.022)],
      peak: 1.13,
      square: 5,
      brim: LowBrim(-180, 180, [0, 0.062], [0, 0.03]),
    ),
    const LowHatLook(LowHatStuff.bucket, clear: true, ribbon: true),
    const {ColorChannel.hat: 0xFFEEF3F5, ColorChannel.hatAccent: 0xFFFFFFFF},
    const {ColorChannel.hat: 'Plastic', ColorChannel.hatAccent: 'Band'},
    const [
      Colorway('Black band', {
        ColorChannel.hat: 0xFFEEF3F5,
        ColorChannel.hatAccent: 0xFF1E1D22,
      }),
      Colorway('Pink', {
        ColorChannel.hat: 0xFFFF7AB8,
        ColorChannel.hatAccent: 0xFFFFFFFF,
      }),
      Colorway('Lime', {
        ColorChannel.hat: 0xFFC0F040,
        ColorChannel.hatAccent: 0xFF2A2A5A,
      }),
    ],
  ),
];
