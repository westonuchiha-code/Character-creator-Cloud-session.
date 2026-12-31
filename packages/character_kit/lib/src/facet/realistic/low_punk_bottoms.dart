// The low-poly figures' punk, club, steampunk and everyday trousers, shorts
// and skirts, from the owner's photos: `ps2_punk_paint.dart` paints what is
// sewn on them, `ps2_photo_paint.dart` their prints (every one our own).
import '../parts.dart';
import 'low_parts.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';
import 'low_skirt.dart';

final lowPunkBottoms = <LowPart>[
  LowPart(
    id: 'low_skirt_leather_studs',
    slot: PartSlot.bottom,
    label: 'Leather mini, rows of studs',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.046,
        length: 0.27,
        flare: 0.02,
        ease: 0.009,
        fan: 0.08,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.satin, fade: 0),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.studRows},
      folds: 0.25,
      shine: 0.5,
    ),
    own: const {
      ColorChannel.bottom: 0xFF202024,
      ColorChannel.bottomTrim: 0xFF202024,
      ColorChannel.bottomMetal: 0xFFD8DADF,
    },
    names: const {
      ColorChannel.bottomTrim: 'Lining',
      ColorChannel.bottomMetal: 'Studs',
    },
    colorways: const [
      Colorway('Oxblood and brass', {
        ColorChannel.bottom: 0xFF5A1420,
        ColorChannel.bottomTrim: 0xFF5A1420,
        ColorChannel.bottomMetal: 0xFFD0A050,
      }),
      Colorway('White and black', {
        ColorChannel.bottom: 0xFFE8E6E2,
        ColorChannel.bottomTrim: 0xFFE8E6E2,
        ColorChannel.bottomMetal: 0xFF2A2A30,
      }),
      Colorway('Petrol', {
        ColorChannel.bottom: 0xFF14505A,
        ColorChannel.bottomTrim: 0xFF14505A,
        ColorChannel.bottomMetal: 0xFFE8E8EC,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_leopard',
    slot: PartSlot.bottom,
    label: 'Leopard mini',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.046,
        length: 0.27,
        flare: 0.02,
        ease: 0.009,
        fan: 0.08,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.leopard,
        at: 0.03,
        fade: 0,
      ),
      sewn: {LowSkirtSewn.band},
      folds: 0.2,
    ),
    own: const {
      ColorChannel.bottom: 0xFFD9A65C,
      ColorChannel.bottomTrim: 0xFF1E1614,
      ColorChannel.bottomMetal: 0xFF9A5E2A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Rings',
      ColorChannel.bottomMetal: 'Inside the rings',
    },
    colorways: const [
      Colorway('Snow', {
        ColorChannel.bottom: 0xFFE8E6E4,
        ColorChannel.bottomTrim: 0xFF26262C,
        ColorChannel.bottomMetal: 0xFF8E929A,
      }),
      Colorway('Hot pink', {
        ColorChannel.bottom: 0xFFF25A9C,
        ColorChannel.bottomTrim: 0xFF2A1022,
        ColorChannel.bottomMetal: 0xFFB0246A,
      }),
      Colorway('Lime', {
        ColorChannel.bottom: 0xFFB8E040,
        ColorChannel.bottomTrim: 0xFF18241A,
        ColorChannel.bottomMetal: 0xFF5A9A2A,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_tartan_rings',
    slot: PartSlot.bottom,
    label: 'Tartan mini, straps and rings',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.05,
        length: 0.27,
        flare: 0.3,
        wave: 0.012,
        hug: 0.02,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.check, fade: 0),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.ringStraps},
      pleats: 20,
      folds: 0,
    ),
    own: const {
      ColorChannel.bottom: 0xFFA81C28,
      ColorChannel.bottomTrim: 0xFF1A1A1E,
      ColorChannel.bottomMetal: 0xFFE0E2E6,
    },
    names: const {
      ColorChannel.bottomTrim: 'Check, straps',
      ColorChannel.bottomMetal: 'Check, rings',
    },
    colorways: const [
      Colorway('Violet', {
        ColorChannel.bottom: 0xFF5A2E96,
        ColorChannel.bottomTrim: 0xFF18141E,
        ColorChannel.bottomMetal: 0xFFE8D8F0,
      }),
      Colorway('Acid green', {
        ColorChannel.bottom: 0xFF8AC82A,
        ColorChannel.bottomTrim: 0xFF16201A,
        ColorChannel.bottomMetal: 0xFFF0F0E0,
      }),
      Colorway('Grey and orange', {
        ColorChannel.bottom: 0xFF5C6068,
        ColorChannel.bottomTrim: 0xFF1E1E22,
        ColorChannel.bottomMetal: 0xFFFF8A2A,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_cow',
    slot: PartSlot.bottom,
    label: 'Cow-patch skirt',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.046,
        length: 0.27,
        flare: 0.02,
        ease: 0.009,
        fan: 0.08,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.hide,
        at: 0.085,
        fade: 0,
      ),
      sewn: {LowSkirtSewn.band},
      folds: 0.15,
    ),
    own: const {
      ColorChannel.bottom: 0xFFF0EAE0,
      ColorChannel.bottomTrim: 0xFF1C1A1C,
      ColorChannel.bottomMetal: 0xFFF0EAE0,
    },
    names: const {
      ColorChannel.bottomTrim: 'Patches',
      ColorChannel.bottomMetal: 'Lining',
    },
    colorways: const [
      Colorway('Brown', {
        ColorChannel.bottom: 0xFFF0E4D0,
        ColorChannel.bottomTrim: 0xFF7A4424,
        ColorChannel.bottomMetal: 0xFFF0E4D0,
      }),
      Colorway('Pink', {
        ColorChannel.bottom: 0xFFFFD8E4,
        ColorChannel.bottomTrim: 0xFFE0508A,
        ColorChannel.bottomMetal: 0xFFFFD8E4,
      }),
      Colorway('Night', {
        ColorChannel.bottom: 0xFF2A2A3A,
        ColorChannel.bottomTrim: 0xFF8AD0F0,
        ColorChannel.bottomMetal: 0xFF2A2A3A,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_tartan_zip',
    slot: PartSlot.bottom,
    label: 'Checked mini, zip all the way down',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.046,
        length: 0.27,
        flare: 0.02,
        ease: 0.009,
        fan: 0.08,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.check, fade: 0),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.fullZip},
      folds: 0.2,
    ),
    own: const {
      ColorChannel.bottom: 0xFFF0C020,
      ColorChannel.bottomTrim: 0xFF1C1C20,
      ColorChannel.bottomMetal: 0xFFE4E4E8,
    },
    names: const {
      ColorChannel.bottomTrim: 'Check',
      ColorChannel.bottomMetal: 'Check, zips',
    },
    colorways: const [
      Colorway('Red', {
        ColorChannel.bottom: 0xFFC02030,
        ColorChannel.bottomTrim: 0xFF1A1A22,
        ColorChannel.bottomMetal: 0xFFE8E8EC,
      }),
      Colorway('Mint', {
        ColorChannel.bottom: 0xFF7AD8B8,
        ColorChannel.bottomTrim: 0xFF20403A,
        ColorChannel.bottomMetal: 0xFFF4F4F0,
      }),
      Colorway('Blue', {
        ColorChannel.bottom: 0xFF2A54B0,
        ColorChannel.bottomTrim: 0xFF141A30,
        ColorChannel.bottomMetal: 0xFFF0D060,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_argyle_hearts',
    slot: PartSlot.bottom,
    label: 'Knitted skirt, diamonds and hearts',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.05,
        length: 0.27,
        flare: 0.3,
        wave: 0.012,
        hug: 0.02,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.argyle,
        at: 0.062,
        fade: 0,
      ),
      sewn: {LowSkirtSewn.band},
      pleats: 0,
      folds: 0.4,
    ),
    own: const {
      ColorChannel.bottom: 0xFF2A2E4A,
      ColorChannel.bottomTrim: 0xFFD84A5E,
      ColorChannel.bottomMetal: 0xFFF6EEDC,
    },
    names: const {
      ColorChannel.bottomTrim: 'Diamonds',
      ColorChannel.bottomMetal: 'Hearts, lines',
    },
    colorways: const [
      Colorway('Forest', {
        ColorChannel.bottom: 0xFF1E4A38,
        ColorChannel.bottomTrim: 0xFFE0A83A,
        ColorChannel.bottomMetal: 0xFFF4F0E0,
      }),
      Colorway('Lilac', {
        ColorChannel.bottom: 0xFFC8B4E8,
        ColorChannel.bottomTrim: 0xFF6A4AA8,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Cocoa', {
        ColorChannel.bottom: 0xFF5A3A2C,
        ColorChannel.bottomTrim: 0xFFF09AB0,
        ColorChannel.bottomMetal: 0xFFFFF0DC,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_pointed',
    slot: PartSlot.bottom,
    label: 'Pointed hem over a second layer',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.05,
        length: 0.31,
        flare: 0.34,
        wave: 0.014,
        hug: 0.02,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.jersey, fade: 0),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.pointed},
      folds: 0.7,
    ),
    own: const {
      ColorChannel.bottom: 0xFF3E6A3A,
      ColorChannel.bottomTrim: 0xFFC8A860,
      ColorChannel.bottomMetal: 0xFFC8A860,
    },
    names: const {
      ColorChannel.bottomTrim: 'Lower layer',
      ColorChannel.bottomMetal: 'Lining',
    },
    colorways: const [
      Colorway('Black and plum', {
        ColorChannel.bottom: 0xFF232126,
        ColorChannel.bottomTrim: 0xFF7A2A6A,
        ColorChannel.bottomMetal: 0xFF7A2A6A,
      }),
      Colorway('Rust and teal', {
        ColorChannel.bottom: 0xFFB8542A,
        ColorChannel.bottomTrim: 0xFF1E7A7A,
        ColorChannel.bottomMetal: 0xFF1E7A7A,
      }),
      Colorway('Sky and cream', {
        ColorChannel.bottom: 0xFF7AB8E0,
        ColorChannel.bottomTrim: 0xFFFFF4DC,
        ColorChannel.bottomMetal: 0xFFFFF4DC,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_mail',
    slot: PartSlot.bottom,
    label: 'Chainmail mini',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.044,
        length: 0.255,
        flare: 0.05,
        ease: 0.009,
        fan: 0.1,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.mail,
        at: 0.0125,
        fade: 0,
      ),
      sewn: {LowSkirtSewn.drape},
      folds: 0.4,
    ),
    own: const {
      ColorChannel.bottom: 0xFFC8CCD4,
      ColorChannel.bottomTrim: 0xFFC8CCD4,
      ColorChannel.bottomMetal: 0xFFC8CCD4,
    },
    names: const {
      ColorChannel.bottomTrim: 'Rings',
      ColorChannel.bottomMetal: 'Lining',
    },
    colorways: const [
      Colorway('Gold', {
        ColorChannel.bottom: 0xFFE0B04A,
        ColorChannel.bottomTrim: 0xFFE0B04A,
        ColorChannel.bottomMetal: 0xFFE0B04A,
      }),
      Colorway('Gunmetal', {
        ColorChannel.bottom: 0xFF5A6070,
        ColorChannel.bottomTrim: 0xFF5A6070,
        ColorChannel.bottomMetal: 0xFF5A6070,
      }),
      Colorway('Rose', {
        ColorChannel.bottom: 0xFFE8A8A8,
        ColorChannel.bottomTrim: 0xFFE8A8A8,
        ColorChannel.bottomMetal: 0xFFE8A8A8,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_scrubber',
    slot: PartSlot.bottom,
    label: 'Skirt of net scrubbers',
    cut: LowBottomCut.skirt(
      const LowSkirt(rise: 0.05, length: 0.28, flare: 0.16),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.scrub,
        at: 0.052,
        fade: 0,
      ),
      sewn: {},
      folds: 0.2,
    ),
    own: const {
      ColorChannel.bottom: 0xFFF05A8C,
      ColorChannel.bottomTrim: 0xFF38C0C8,
      ColorChannel.bottomMetal: 0xFFF8D03A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Second net',
      ColorChannel.bottomMetal: 'Third net',
    },
    colorways: const [
      Colorway('Blues', {
        ColorChannel.bottom: 0xFF2A6AD8,
        ColorChannel.bottomTrim: 0xFF7AD0F0,
        ColorChannel.bottomMetal: 0xFFF4F8FF,
      }),
      Colorway('Citrus', {
        ColorChannel.bottom: 0xFFFF8A2A,
        ColorChannel.bottomTrim: 0xFFC8E03A,
        ColorChannel.bottomMetal: 0xFFFFE88A,
      }),
      Colorway('Night', {
        ColorChannel.bottom: 0xFF3A2A6A,
        ColorChannel.bottomTrim: 0xFFE04A9A,
        ColorChannel.bottomMetal: 0xFF2AD8B0,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_tiers_piped',
    slot: PartSlot.bottom,
    label: 'Black tiers, white piping',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.055,
        length: 0.31,
        flare: 0.26,
        tiers: [0.3, 0.62],
        ruffle: 0.02,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.jersey, fade: 0),
      sewn: {LowSkirtSewn.gathers, LowSkirtSewn.piping},
      folds: 0.6,
    ),
    own: const {
      ColorChannel.bottom: 0xFF1E1E24,
      ColorChannel.bottomTrim: 0xFFF6F6F2,
      ColorChannel.bottomMetal: 0xFFF6F6F2,
    },
    names: const {
      ColorChannel.bottomTrim: 'Piping',
      ColorChannel.bottomMetal: 'Lining',
    },
    colorways: const [
      Colorway('Red and black', {
        ColorChannel.bottom: 0xFFC8283A,
        ColorChannel.bottomTrim: 0xFF18181C,
        ColorChannel.bottomMetal: 0xFF18181C,
      }),
      Colorway('Cream and navy', {
        ColorChannel.bottom: 0xFFFFF2DC,
        ColorChannel.bottomTrim: 0xFF22305A,
        ColorChannel.bottomMetal: 0xFF22305A,
      }),
      Colorway('Mint and brown', {
        ColorChannel.bottom: 0xFFA8E0C8,
        ColorChannel.bottomTrim: 0xFF5A3A2A,
        ColorChannel.bottomMetal: 0xFF5A3A2A,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_corset_waist',
    slot: PartSlot.bottom,
    label: 'Striped skirt, laced corset waist',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.075,
        length: 0.33,
        flare: 0.3,
        wave: 0.014,
        hug: 0.05,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.pinstripes,
        at: 0.024,
        fade: 0,
      ),
      sewn: {LowSkirtSewn.lacedWaist},
      folds: 0.6,
    ),
    own: const {
      ColorChannel.bottom: 0xFF4A3A34,
      ColorChannel.bottomTrim: 0xFFC8B088,
      ColorChannel.bottomMetal: 0xFFD0A050,
    },
    names: const {
      ColorChannel.bottomTrim: 'Stripes, waist',
      ColorChannel.bottomMetal: 'Laces, eyelets',
    },
    colorways: const [
      Colorway('Navy and red', {
        ColorChannel.bottom: 0xFF1E2646,
        ColorChannel.bottomTrim: 0xFFA8283A,
        ColorChannel.bottomMetal: 0xFFE8D8A8,
      }),
      Colorway('Moss and copper', {
        ColorChannel.bottom: 0xFF4A5A34,
        ColorChannel.bottomTrim: 0xFFB86A3A,
        ColorChannel.bottomMetal: 0xFFF0D8A0,
      }),
      Colorway('Grey and violet', {
        ColorChannel.bottom: 0xFF8A8E9A,
        ColorChannel.bottomTrim: 0xFF4A2E6A,
        ColorChannel.bottomMetal: 0xFFE8E8F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_brocade_ruffles',
    slot: PartSlot.bottom,
    label: 'Brocade skirt, ruffled tiers',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.055,
        length: 0.31,
        flare: 0.24,
        tiers: [0.42, 0.72],
        ruffle: 0.024,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.brocade,
        at: 0.05,
        fade: 0,
      ),
      sewn: {LowSkirtSewn.gathers, LowSkirtSewn.lace},
      folds: 0.6,
    ),
    own: const {
      ColorChannel.bottom: 0xFF5A2432,
      ColorChannel.bottomTrim: 0xFFC89A5A,
      ColorChannel.bottomMetal: 0xFFF0D8A0,
    },
    names: const {
      ColorChannel.bottomTrim: 'Leaves, lace',
      ColorChannel.bottomMetal: 'Buds',
    },
    colorways: const [
      Colorway('Peacock', {
        ColorChannel.bottom: 0xFF14505A,
        ColorChannel.bottomTrim: 0xFF6AC0A0,
        ColorChannel.bottomMetal: 0xFFF0C860,
      }),
      Colorway('Ink and silver', {
        ColorChannel.bottom: 0xFF22243A,
        ColorChannel.bottomTrim: 0xFFA8B0C8,
        ColorChannel.bottomMetal: 0xFFE8ECF4,
      }),
      Colorway('Copper', {
        ColorChannel.bottom: 0xFFA85A2E,
        ColorChannel.bottomTrim: 0xFF3A2420,
        ColorChannel.bottomMetal: 0xFFF4D8A8,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_hide_snake',
    slot: PartSlot.bottom,
    label: 'Snakeskin mini',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.046,
        length: 0.27,
        flare: 0.02,
        ease: 0.009,
        fan: 0.08,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.snake,
        at: 0.05,
        fade: 0,
      ),
      sewn: {LowSkirtSewn.zip},
      folds: 0.15,
      shine: 0.25,
    ),
    own: const {
      ColorChannel.bottom: 0xFFD8C8A0,
      ColorChannel.bottomTrim: 0xFF3A2E26,
      ColorChannel.bottomMetal: 0xFF9A7A4A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Dark scales',
      ColorChannel.bottomMetal: 'Middle scales, zip',
    },
    colorways: const [
      Colorway('Grey', {
        ColorChannel.bottom: 0xFFD0D4D8,
        ColorChannel.bottomTrim: 0xFF2A2E36,
        ColorChannel.bottomMetal: 0xFF80868E,
      }),
      Colorway('Emerald', {
        ColorChannel.bottom: 0xFF7AC88A,
        ColorChannel.bottomTrim: 0xFF123A2A,
        ColorChannel.bottomMetal: 0xFF2A8A5A,
      }),
      Colorway('Coral', {
        ColorChannel.bottom: 0xFFFFB8A0,
        ColorChannel.bottomTrim: 0xFF7A2A3A,
        ColorChannel.bottomMetal: 0xFFE86A5A,
      }),
    ],
  ),
  LowPart(
    id: 'low_cargos_two_tone',
    slot: PartSlot.bottom,
    label: 'Two-tone cargo trousers',
    cut: LowBottomCut(LowLegCuts.loose, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        sewn: {LowSewn.sides, LowSewn.cargo},
        fade: 0.2,
        folds: 0.9,
        stack: 0.7,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF2C3038,
      ColorChannel.bottomTrim: 0xFFB8BCC4,
      ColorChannel.bottomMetal: 0xFFE0E0E4,
    },
    names: const {
      ColorChannel.bottomTrim: 'Side panels',
      ColorChannel.bottomMetal: 'Buttons',
    },
    colorways: const [
      Colorway('Navy and orange', {
        ColorChannel.bottom: 0xFF22305A,
        ColorChannel.bottomTrim: 0xFFE87A2A,
        ColorChannel.bottomMetal: 0xFFF0F0F0,
      }),
      Colorway('Olive and black', {
        ColorChannel.bottom: 0xFF5A6238,
        ColorChannel.bottomTrim: 0xFF1E1E20,
        ColorChannel.bottomMetal: 0xFFC8B070,
      }),
      Colorway('Plum and pink', {
        ColorChannel.bottom: 0xFF4A1E46,
        ColorChannel.bottomTrim: 0xFFE88AB8,
        ColorChannel.bottomMetal: 0xFFF0E0F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_scrawl',
    slot: PartSlot.bottom,
    label: 'Wide trousers, painted all over',
    cut: LowBottomCut(LowLegCuts.wide, rise: 0.02),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.scrawl,
        at: 0.082,
        folds: 0.8,
        stack: 0.7,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF2A2C34,
      ColorChannel.bottomTrim: 0xFFF2F0EA,
      ColorChannel.bottomMetal: 0xFFE04A3A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Paint',
      ColorChannel.bottomMetal: 'Second paint',
    },
    colorways: const [
      Colorway('Blue denim', {
        ColorChannel.bottom: 0xFF4A6E9E,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
        ColorChannel.bottomMetal: 0xFFFFD83A,
      }),
      Colorway('Ecru', {
        ColorChannel.bottom: 0xFFE8E0CC,
        ColorChannel.bottomTrim: 0xFF1E1E24,
        ColorChannel.bottomMetal: 0xFF2A7AD8,
      }),
      Colorway('Pink', {
        ColorChannel.bottom: 0xFFE88AAE,
        ColorChannel.bottomTrim: 0xFF3A1A4A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
    ],
  ),
  LowPart(
    id: 'low_joggers_camo_piped',
    slot: PartSlot.bottom,
    label: 'Camo track trousers, striped sides',
    cut: LowBottomCut(LowLegCuts.gathered, rise: 0.045),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.camo,
        waist: LowWaist.drawstring,
        sewn: {LowSewn.stripes},
        fade: 0,
        folds: 0.9,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF2A7A7E,
      ColorChannel.bottomTrim: 0xFF14383E,
      ColorChannel.bottomMetal: 0xFFA8DCD0,
    },
    names: const {
      ColorChannel.bottomTrim: 'Dark blotches, stripes',
      ColorChannel.bottomMetal: 'Light blotches',
    },
    colorways: const [
      Colorway('Rose', {
        ColorChannel.bottom: 0xFFC86A84,
        ColorChannel.bottomTrim: 0xFF5A2238,
        ColorChannel.bottomMetal: 0xFFF4C8D0,
      }),
      Colorway('Desert', {
        ColorChannel.bottom: 0xFFC8A878,
        ColorChannel.bottomTrim: 0xFF6A4A2E,
        ColorChannel.bottomMetal: 0xFFF0E0C0,
      }),
      Colorway('Violet', {
        ColorChannel.bottom: 0xFF6A52A8,
        ColorChannel.bottomTrim: 0xFF2A1E52,
        ColorChannel.bottomMetal: 0xFFC8B8F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_stars_over',
    slot: PartSlot.bottom,
    label: 'Frayed jeans, stars laid over',
    cut: LowBottomCut(LowLegCuts.straight, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.starsOver, LowSewn.frayed},
        fade: 1,
        stack: 0.4,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF6A90BC,
      ColorChannel.bottomTrim: 0xFF1E2A4A,
      ColorChannel.bottomMetal: 0xFFE8ECF2,
    },
    names: const {
      ColorChannel.bottomTrim: 'Dark stars',
      ColorChannel.bottomMetal: 'Pale stars, buttons',
    },
    colorways: const [
      Colorway('Black and red', {
        ColorChannel.bottom: 0xFF33343C,
        ColorChannel.bottomTrim: 0xFFC8283A,
        ColorChannel.bottomMetal: 0xFFF0F0F0,
      }),
      Colorway('White and gold', {
        ColorChannel.bottom: 0xFFE8E8E8,
        ColorChannel.bottomTrim: 0xFFD8A83A,
        ColorChannel.bottomMetal: 0xFF3A3A46,
      }),
      Colorway('Indigo and pink', {
        ColorChannel.bottom: 0xFF2E3E6A,
        ColorChannel.bottomTrim: 0xFFF07AB0,
        ColorChannel.bottomMetal: 0xFFF8E8F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_jeans_bone_hand',
    slot: PartSlot.bottom,
    label: 'Strapped black jeans, bony hand',
    cut: LowBottomCut(LowLegCuts.skinny, loose: false, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.straps, LowSewn.rips, LowSewn.boneHand},
        fade: 0.5,
        folds: 0.4,
      ),
      fine: true,
    ),
    own: const {
      ColorChannel.bottom: 0xFF24242A,
      ColorChannel.bottomTrim: 0xFF18181C,
      ColorChannel.bottomMetal: 0xFFEDEAE0,
    },
    names: const {
      ColorChannel.bottomTrim: 'Straps',
      ColorChannel.bottomMetal: 'Bones, buckles',
    },
    colorways: const [
      Colorway('Grey, glowing', {
        ColorChannel.bottom: 0xFF4A4E58,
        ColorChannel.bottomTrim: 0xFF1E1E22,
        ColorChannel.bottomMetal: 0xFFB8F06A,
      }),
      Colorway('Blood', {
        ColorChannel.bottom: 0xFF5A1620,
        ColorChannel.bottomTrim: 0xFF1A1012,
        ColorChannel.bottomMetal: 0xFFF4E8E0,
      }),
      Colorway('Bleached', {
        ColorChannel.bottom: 0xFFC8CCD4,
        ColorChannel.bottomTrim: 0xFF2A2A30,
        ColorChannel.bottomMetal: 0xFF1E1E24,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_scraps',
    slot: PartSlot.bottom,
    label: 'Wide trousers of sewn scraps',
    cut: LowBottomCut(LowLegCuts.wide, rise: 0.045),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.scraps,
        at: 0.105,
        waist: LowWaist.elastic,
        fade: 0,
        folds: 0.8,
        stack: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF8A2E3E,
      ColorChannel.bottomTrim: 0xFF2E4A7A,
      ColorChannel.bottomMetal: 0xFFD8A040,
    },
    names: const {
      ColorChannel.bottomTrim: 'Second scraps',
      ColorChannel.bottomMetal: 'Third scraps',
    },
    colorways: const [
      Colorway('Meadow', {
        ColorChannel.bottom: 0xFF3A7A4A,
        ColorChannel.bottomTrim: 0xFFE8D070,
        ColorChannel.bottomMetal: 0xFFC85A3A,
      }),
      Colorway('Candy', {
        ColorChannel.bottom: 0xFFF08AB0,
        ColorChannel.bottomTrim: 0xFF7AC8E8,
        ColorChannel.bottomMetal: 0xFFFFF0A8,
      }),
      Colorway('Denim and rust', {
        ColorChannel.bottom: 0xFF3E5E8E,
        ColorChannel.bottomTrim: 0xFFB0562E,
        ColorChannel.bottomMetal: 0xFFE8DCC0,
      }),
    ],
  ),
  LowPart(
    id: 'low_chaps_cow',
    slot: PartSlot.bottom,
    label: 'Cow-hide chaps over jeans',
    cut: LowBottomCut(LowLegCuts.flare, loose: false, rise: 0.02),
    paint: LowBottomPaint(
      const LowTrousers(sewn: {LowSewn.chaps}, fade: 1, folds: 0.3),
    ),
    own: const {
      ColorChannel.bottom: 0xFF5E86B4,
      ColorChannel.bottomTrim: 0xFF1E1A1A,
      ColorChannel.bottomMetal: 0xFFF2ECE2,
    },
    names: const {
      ColorChannel.bottomTrim: 'Patches, edges',
      ColorChannel.bottomMetal: 'Hide',
    },
    colorways: const [
      Colorway('Brown on black', {
        ColorChannel.bottom: 0xFF2A2C32,
        ColorChannel.bottomTrim: 0xFF7A4424,
        ColorChannel.bottomMetal: 0xFFF0E2CC,
      }),
      Colorway('Pink on white', {
        ColorChannel.bottom: 0xFFE8EAEE,
        ColorChannel.bottomTrim: 0xFFE0508A,
        ColorChannel.bottomMetal: 0xFFFFE0EA,
      }),
      Colorway('Rust on indigo', {
        ColorChannel.bottom: 0xFF2E3E62,
        ColorChannel.bottomTrim: 0xFF3A2018,
        ColorChannel.bottomMetal: 0xFFD88A4A,
      }),
    ],
  ),
  LowPart(
    id: 'low_flares_snake',
    slot: PartSlot.bottom,
    label: 'Snakeskin flares',
    cut: LowBottomCut(LowLegCuts.bigFlare, loose: false, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.snake,
        at: 0.06,
        waist: LowWaist.elastic,
        fade: 0,
        folds: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFD8C09A,
      ColorChannel.bottomTrim: 0xFF33261E,
      ColorChannel.bottomMetal: 0xFF94683E,
    },
    names: const {
      ColorChannel.bottomTrim: 'Dark scales',
      ColorChannel.bottomMetal: 'Middle scales',
    },
    colorways: const [
      Colorway('Ice', {
        ColorChannel.bottom: 0xFFDCE4EC,
        ColorChannel.bottomTrim: 0xFF2E3A4E,
        ColorChannel.bottomMetal: 0xFF8A9CB4,
      }),
      Colorway('Jungle', {
        ColorChannel.bottom: 0xFFB8C86A,
        ColorChannel.bottomTrim: 0xFF1E3A22,
        ColorChannel.bottomMetal: 0xFF5A8A3A,
      }),
      Colorway('Sunset', {
        ColorChannel.bottom: 0xFFFFC07A,
        ColorChannel.bottomTrim: 0xFF6A1E3E,
        ColorChannel.bottomMetal: 0xFFE05A4A,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_gym_piped',
    slot: PartSlot.bottom,
    label: 'Gym shorts, piped edges',
    cut: LowBottomCut(LowLegCuts.hotShorts, loose: false, rise: 0.04),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.elastic,
        sewn: {LowSewn.piped, LowSewn.band},
        fade: 0,
        folds: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF1A1C24,
      ColorChannel.bottomTrim: 0xFFF6F6F6,
      ColorChannel.bottomMetal: 0xFFF6F6F6,
    },
    names: const {
      ColorChannel.bottomTrim: 'Piping, waist',
      ColorChannel.bottomMetal: 'Cord',
    },
    colorways: const [
      Colorway('Red', {
        ColorChannel.bottom: 0xFFD0283A,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Green and gold', {
        ColorChannel.bottom: 0xFF1E6A42,
        ColorChannel.bottomTrim: 0xFFFFC83A,
        ColorChannel.bottomMetal: 0xFFFFC83A,
      }),
      Colorway('Sky and navy', {
        ColorChannel.bottom: 0xFF8AC8F0,
        ColorChannel.bottomTrim: 0xFF1E2A56,
        ColorChannel.bottomMetal: 0xFF1E2A56,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_chains',
    slot: PartSlot.bottom,
    label: 'Leather shorts, chains at the side',
    cut: LowBottomCut(LowLegCuts.hotShorts, loose: false, rise: 0.045),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.satin,
        waist: LowWaist.belted,
        sewn: {LowSewn.sideChains},
        fade: 0,
        folds: 0.3,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF1E1E22,
      ColorChannel.bottomTrim: 0xFF2A2A30,
      ColorChannel.bottomMetal: 0xFFDCDEE4,
    },
    names: const {
      ColorChannel.bottomTrim: 'Belt',
      ColorChannel.bottomMetal: 'Chains, buckle',
    },
    colorways: const [
      Colorway('Silver', {
        ColorChannel.bottom: 0xFFB8BEC8,
        ColorChannel.bottomTrim: 0xFF2A2A30,
        ColorChannel.bottomMetal: 0xFFE8EAF0,
      }),
      Colorway('Cherry', {
        ColorChannel.bottom: 0xFF9A1428,
        ColorChannel.bottomTrim: 0xFF1E1E22,
        ColorChannel.bottomMetal: 0xFFE0B050,
      }),
      Colorway('Violet', {
        ColorChannel.bottom: 0xFF4A2A7A,
        ColorChannel.bottomTrim: 0xFF1E1828,
        ColorChannel.bottomMetal: 0xFFE0E0F0,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_wrap',
    slot: PartSlot.bottom,
    label: 'Wide trousers, wrapped and tied',
    cut: LowBottomCut(LowLegCuts.wide, rise: 0.055),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.twill,
        waist: LowWaist.elastic,
        sewn: {LowSewn.wrapFront},
        fade: 0,
        folds: 1,
        stack: 0.3,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF3A4A44,
      ColorChannel.bottomTrim: 0xFFD8B070,
      ColorChannel.bottomMetal: 0xFFD8B070,
    },
    names: const {
      ColorChannel.bottomTrim: 'Tie',
      ColorChannel.bottomMetal: 'Lining',
    },
    colorways: const [
      Colorway('Brick and cream', {
        ColorChannel.bottom: 0xFFB04A32,
        ColorChannel.bottomTrim: 0xFFFFF0D8,
        ColorChannel.bottomMetal: 0xFFFFF0D8,
      }),
      Colorway('Black and red', {
        ColorChannel.bottom: 0xFF222226,
        ColorChannel.bottomTrim: 0xFFD02A3A,
        ColorChannel.bottomMetal: 0xFFD02A3A,
      }),
      Colorway('Lilac and navy', {
        ColorChannel.bottom: 0xFFB8A0DC,
        ColorChannel.bottomTrim: 0xFF22305A,
        ColorChannel.bottomMetal: 0xFF22305A,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_faded_black',
    slot: PartSlot.bottom,
    label: 'Faded black shorts, frayed',
    cut: LowBottomCut(LowLegCuts.hotShorts, loose: false, rise: 0.055),
    paint: LowBottomPaint(
      const LowTrousers(
        sewn: {LowSewn.frayed, LowSewn.bleach},
        fade: 1.2,
        folds: 0.3,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF3A3B42,
      ColorChannel.bottomTrim: 0xFFC8CCD4,
      ColorChannel.bottomMetal: 0xFFC8A060,
    },
    names: const {
      ColorChannel.bottomTrim: 'Fraying',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('White denim', {
        ColorChannel.bottom: 0xFFECECEA,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
        ColorChannel.bottomMetal: 0xFFB08A50,
      }),
      Colorway('Teal', {
        ColorChannel.bottom: 0xFF2A6A72,
        ColorChannel.bottomTrim: 0xFFC8F0E8,
        ColorChannel.bottomMetal: 0xFFE0E0E4,
      }),
      Colorway('Rust', {
        ColorChannel.bottom: 0xFFA85030,
        ColorChannel.bottomTrim: 0xFFFFD8B0,
        ColorChannel.bottomMetal: 0xFFD8B070,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_fur_points',
    slot: PartSlot.bottom,
    label: 'Glossy mini, dyed fur in points',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.046,
        length: 0.27,
        flare: 0.1,
        ease: 0.009,
        fan: 0.3,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.satin, fade: 0),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.furPoints},
      folds: 0.25,
      shine: 0.5,
    ),
    own: const {
      ColorChannel.bottom: 0xFFFF5AB0,
      ColorChannel.bottomTrim: 0xFFFFE24A,
      ColorChannel.bottomMetal: 0xFF8AE83A,
    },
    names: const {
      ColorChannel.bottomTrim: 'First fur',
      ColorChannel.bottomMetal: 'Second fur',
    },
    colorways: const [
      Colorway('Ice', {
        ColorChannel.bottom: 0xFF4AB8F0,
        ColorChannel.bottomTrim: 0xFFE8F4FF,
        ColorChannel.bottomMetal: 0xFF8AA8E8,
      }),
      Colorway('Ember', {
        ColorChannel.bottom: 0xFF2A1E2A,
        ColorChannel.bottomTrim: 0xFFF0581A,
        ColorChannel.bottomMetal: 0xFFFFC02A,
      }),
      Colorway('Grape', {
        ColorChannel.bottom: 0xFF7A3AD0,
        ColorChannel.bottomTrim: 0xFFFF8AD0,
        ColorChannel.bottomMetal: 0xFF3AD0C0,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_washed_scallop',
    slot: PartSlot.bottom,
    label: 'Washed denim yoke, laced, over a check',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.05,
        length: 0.3,
        flare: 0.3,
        ease: 0.008,
        soft: 0.01,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.washed,
        at: 0.06,
        fade: 0,
      ),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.scallopLaced},
      folds: 0.8,
    ),
    own: const {
      ColorChannel.bottom: 0xFFD898A8,
      ColorChannel.bottomTrim: 0xFF8A2A48,
      ColorChannel.bottomMetal: 0xFF1E1C20,
    },
    names: const {
      ColorChannel.bottomTrim: 'Checked cloth and wash',
      ColorChannel.bottomMetal: 'Laces',
    },
    colorways: const [
      Colorway('Sky and navy', {
        ColorChannel.bottom: 0xFFA8C8E8,
        ColorChannel.bottomTrim: 0xFF2A3A6A,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Moss and gold', {
        ColorChannel.bottom: 0xFF7A8A5A,
        ColorChannel.bottomTrim: 0xFFE0B04A,
        ColorChannel.bottomMetal: 0xFF2A2A1E,
      }),
      Colorway('Stone and lime', {
        ColorChannel.bottom: 0xFF8A8890,
        ColorChannel.bottomTrim: 0xFFA8E02A,
        ColorChannel.bottomMetal: 0xFF1E1C20,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_pleats_chains',
    slot: PartSlot.bottom,
    label: 'Pleated mini, belt and hanging chains',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.046,
        length: 0.26,
        flare: 0.36,
        wave: 0.012,
        hug: 0.02,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(cloth: LowCloth.twill, fade: 0),
      sewn: {LowSkirtSewn.belt, LowSkirtSewn.chains, LowSkirtSewn.piping},
      pleats: 26,
      folds: 0.4,
    ),
    own: const {
      ColorChannel.bottom: 0xFF232328,
      ColorChannel.bottomTrim: 0xFF9AE82A,
      ColorChannel.bottomMetal: 0xFFC8CCD4,
    },
    names: const {
      ColorChannel.bottomTrim: 'Belt and hem line',
      ColorChannel.bottomMetal: 'Chains',
    },
    colorways: const [
      Colorway('Red and gold', {
        ColorChannel.bottom: 0xFFA81C28,
        ColorChannel.bottomTrim: 0xFF1E1C20,
        ColorChannel.bottomMetal: 0xFFE8B84A,
      }),
      Colorway('White and violet', {
        ColorChannel.bottom: 0xFFF0EEEA,
        ColorChannel.bottomTrim: 0xFF6A3AC0,
        ColorChannel.bottomMetal: 0xFFD8DCE4,
      }),
      Colorway('Navy and orange', {
        ColorChannel.bottom: 0xFF22305A,
        ColorChannel.bottomTrim: 0xFFFF7A1A,
        ColorChannel.bottomMetal: 0xFFE8ECF2,
      }),
    ],
  ),
  LowPart(
    id: 'low_skirt_puffball',
    slot: PartSlot.bottom,
    label: 'Puffball skirt, eyes all over',
    cut: LowBottomCut.skirt(
      const LowSkirt(
        rise: 0.05,
        length: 0.28,
        flare: 0.5,
        ease: 0.012,
        soft: 0.02,
      ),
    ),
    paint: const LowSkirtPaint(
      cloth: LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.eyes,
        at: 0.034,
        fade: 0,
      ),
      sewn: {LowSkirtSewn.band, LowSkirtSewn.gathers},
      folds: 1,
    ),
    own: const {
      ColorChannel.bottom: 0xFFD81E5A,
      ColorChannel.bottomTrim: 0xFF1E1C22,
      ColorChannel.bottomMetal: 0xFFFFFFFF,
    },
    names: const {
      ColorChannel.bottomTrim: 'Iris',
      ColorChannel.bottomMetal: 'White of the eye',
    },
    colorways: const [
      Colorway('Violet and lime', {
        ColorChannel.bottom: 0xFF6A3AC0,
        ColorChannel.bottomTrim: 0xFF8AD82A,
        ColorChannel.bottomMetal: 0xFFF8FFE8,
      }),
      Colorway('Black and gold', {
        ColorChannel.bottom: 0xFF222228,
        ColorChannel.bottomTrim: 0xFFF0B030,
        ColorChannel.bottomMetal: 0xFFFFF6E0,
      }),
      Colorway('Aqua', {
        ColorChannel.bottom: 0xFF7AE0DC,
        ColorChannel.bottomTrim: 0xFF2A5AC0,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_satin_lace',
    slot: PartSlot.bottom,
    label: 'Satin shorts, lace hem',
    cut: LowBottomCut(LowLegCuts.cutoffs, rise: 0.045),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.satin,
        waist: LowWaist.drawstring,
        sewn: {LowSewn.laceHem},
        fade: 0,
        folds: 0.8,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF2A2830,
      ColorChannel.bottomTrim: 0xFF1C1A20,
      ColorChannel.bottomMetal: 0xFFE8E4EC,
    },
    names: const {
      ColorChannel.bottomTrim: 'Lace',
      ColorChannel.bottomMetal: 'Cord',
    },
    colorways: const [
      Colorway('Peach and cream', {
        ColorChannel.bottom: 0xFFFFC0A0,
        ColorChannel.bottomTrim: 0xFFFFF6E4,
        ColorChannel.bottomMetal: 0xFFE08A6A,
      }),
      Colorway('Emerald and black', {
        ColorChannel.bottom: 0xFF1E8A5A,
        ColorChannel.bottomTrim: 0xFF1E1C20,
        ColorChannel.bottomMetal: 0xFFF0D870,
      }),
      Colorway('Lilac and white', {
        ColorChannel.bottom: 0xFFB89AE8,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
        ColorChannel.bottomMetal: 0xFF6A3AC0,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_big_eyelets',
    slot: PartSlot.bottom,
    label: 'Close shorts, slung eyelet belt',
    cut: LowBottomCut(LowLegCuts.hotShorts, loose: false, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.elastic,
        sewn: {LowSewn.bigEyelets},
        fade: 0,
        folds: 0.3,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF222226,
      ColorChannel.bottomTrim: 0xFF2E2C32,
      ColorChannel.bottomMetal: 0xFFD4D8DE,
    },
    names: const {
      ColorChannel.bottomTrim: 'Belt',
      ColorChannel.bottomMetal: 'Eyelets',
    },
    colorways: const [
      Colorway('Cherry and white', {
        ColorChannel.bottom: 0xFFB81E30,
        ColorChannel.bottomTrim: 0xFFF4F0EA,
        ColorChannel.bottomMetal: 0xFF7A808C,
      }),
      Colorway('Cobalt and gold', {
        ColorChannel.bottom: 0xFF2443B8,
        ColorChannel.bottomTrim: 0xFF1E1C24,
        ColorChannel.bottomMetal: 0xFFE8B84A,
      }),
      Colorway('Mint and violet', {
        ColorChannel.bottom: 0xFF8ADCC0,
        ColorChannel.bottomTrim: 0xFF4A2A8A,
        ColorChannel.bottomMetal: 0xFFF0F2F8,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_laced_sides',
    slot: PartSlot.bottom,
    label: 'Slim trousers, laced up the sides',
    cut: LowBottomCut(LowLegCuts.leggings, loose: false, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.satin,
        waist: LowWaist.button,
        sewn: {LowSewn.sideLaces},
        fade: 0,
        folds: 0.4,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF202024,
      ColorChannel.bottomTrim: 0xFF3A3840,
      ColorChannel.bottomMetal: 0xFFC8CCD4,
    },
    names: const {
      ColorChannel.bottomTrim: 'Laces',
      ColorChannel.bottomMetal: 'Eyelets',
    },
    colorways: const [
      Colorway('Oxblood and cream', {
        ColorChannel.bottom: 0xFF5A1420,
        ColorChannel.bottomTrim: 0xFFF4E8D0,
        ColorChannel.bottomMetal: 0xFFE0B04A,
      }),
      Colorway('White and red', {
        ColorChannel.bottom: 0xFFEEECE8,
        ColorChannel.bottomTrim: 0xFFC81E30,
        ColorChannel.bottomMetal: 0xFF8A8E98,
      }),
      Colorway('Petrol and lime', {
        ColorChannel.bottom: 0xFF14505A,
        ColorChannel.bottomTrim: 0xFFA8E82A,
        ColorChannel.bottomMetal: 0xFFE8ECF2,
      }),
    ],
  ),
  LowPart(
    id: 'low_joggers_number',
    slot: PartSlot.bottom,
    label: 'Wide joggers, a number on the thigh',
    cut: LowBottomCut(LowLegCuts.wide, rise: 0.03),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.jersey,
        waist: LowWaist.drawstring,
        sewn: {LowSewn.number},
        fade: 0,
        folds: 1,
        stack: 0.8,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFB4B8BE,
      ColorChannel.bottomTrim: 0xFF22305A,
      ColorChannel.bottomMetal: 0xFFF4F2EC,
    },
    names: const {
      ColorChannel.bottomTrim: 'Number',
      ColorChannel.bottomMetal: 'Cord',
    },
    colorways: const [
      Colorway('Pink and red', {
        ColorChannel.bottom: 0xFFF8B8CC,
        ColorChannel.bottomTrim: 0xFFC81E30,
        ColorChannel.bottomMetal: 0xFFFFFFFF,
      }),
      Colorway('Forest and cream', {
        ColorChannel.bottom: 0xFF2A5A3A,
        ColorChannel.bottomTrim: 0xFFF4E8C8,
        ColorChannel.bottomMetal: 0xFFF4E8C8,
      }),
      Colorway('Black and orange', {
        ColorChannel.bottom: 0xFF26262C,
        ColorChannel.bottomTrim: 0xFFFF7A1A,
        ColorChannel.bottomMetal: 0xFFE8E8EC,
      }),
    ],
  ),
  LowPart(
    id: 'low_shorts_wings',
    slot: PartSlot.bottom,
    label: 'Washed shorts, two stud belts, wings behind',
    cut: LowBottomCut(LowLegCuts.hotShorts, loose: false, rise: 0.025),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.denim,
        waist: LowWaist.button,
        sewn: {LowSewn.studBelts, LowSewn.wings, LowSewn.frayed},
        fade: 0.8,
        folds: 0.3,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF4A4A50,
      ColorChannel.bottomTrim: 0xFF1E1C20,
      ColorChannel.bottomMetal: 0xFFD8DCE2,
    },
    names: const {
      ColorChannel.bottomTrim: 'Belts',
      ColorChannel.bottomMetal: 'Studs and wings',
    },
    colorways: const [
      Colorway('Sky and white', {
        ColorChannel.bottom: 0xFF8AB4DC,
        ColorChannel.bottomTrim: 0xFFFFFFFF,
        ColorChannel.bottomMetal: 0xFFF4F4F8,
      }),
      Colorway('Rust and brass', {
        ColorChannel.bottom: 0xFFA85A34,
        ColorChannel.bottomTrim: 0xFF3A2418,
        ColorChannel.bottomMetal: 0xFFF0C860,
      }),
      Colorway('Violet and lime', {
        ColorChannel.bottom: 0xFF5A3A9A,
        ColorChannel.bottomTrim: 0xFF1E1A2A,
        ColorChannel.bottomMetal: 0xFFB8F03C,
      }),
    ],
  ),
  LowPart(
    id: 'low_dungarees_camo',
    slot: PartSlot.bottom,
    label: 'Camouflage dungarees',
    cut: LowBottomCut(LowLegCuts.straight, rise: 0.05, bib: true),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.camo,
        waist: LowWaist.bib,
        fade: 0,
        folds: 0.9,
        stack: 0.5,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFF7A8A4A,
      ColorChannel.bottomTrim: 0xFF3A4526,
      ColorChannel.bottomMetal: 0xFFC8B87A,
    },
    names: const {
      ColorChannel.bottomTrim: 'Dark blotches',
      ColorChannel.bottomMetal: 'Light blotches, buckles',
    },
    colorways: const [
      Colorway('Pink', {
        ColorChannel.bottom: 0xFFF08AB0,
        ColorChannel.bottomTrim: 0xFF8A2A58,
        ColorChannel.bottomMetal: 0xFFFFD8E6,
      }),
      Colorway('Ice', {
        ColorChannel.bottom: 0xFF8AB8D8,
        ColorChannel.bottomTrim: 0xFF2A4A78,
        ColorChannel.bottomMetal: 0xFFF0F8FF,
      }),
      Colorway('Orange', {
        ColorChannel.bottom: 0xFFE8782A,
        ColorChannel.bottomTrim: 0xFF5A2414,
        ColorChannel.bottomMetal: 0xFFFFD08A,
      }),
    ],
  ),
  LowPart(
    id: 'low_trousers_pegs_checked',
    slot: PartSlot.bottom,
    label: 'Cropped pegs, small checks',
    cut: LowBottomCut(LowLegCuts.taperedCrop, rise: 0.05),
    paint: LowBottomPaint(
      const LowTrousers(
        cloth: LowCloth.photo,
        weave: LowTopWeave.checker,
        at: 0.011,
        waist: LowWaist.button,
        fade: 0,
        folds: 0.6,
      ),
    ),
    own: const {
      ColorChannel.bottom: 0xFFEFECE4,
      ColorChannel.bottomTrim: 0xFF26262B,
      ColorChannel.bottomMetal: 0xFFC8CCD4,
    },
    names: const {
      ColorChannel.bottomTrim: 'Checks',
      ColorChannel.bottomMetal: 'Button',
    },
    colorways: const [
      Colorway('Cherry', {
        ColorChannel.bottom: 0xFFFFE4E0,
        ColorChannel.bottomTrim: 0xFFC8243A,
        ColorChannel.bottomMetal: 0xFFE8B84A,
      }),
      Colorway('Teal and rust', {
        ColorChannel.bottom: 0xFF1E7A78,
        ColorChannel.bottomTrim: 0xFFF0A060,
        ColorChannel.bottomMetal: 0xFFF0E0B0,
      }),
      Colorway('Lilac and navy', {
        ColorChannel.bottom: 0xFFD8C4F4,
        ColorChannel.bottomTrim: 0xFF2A2A68,
        ColorChannel.bottomMetal: 0xFFF0F2F8,
      }),
    ],
  ),
];
