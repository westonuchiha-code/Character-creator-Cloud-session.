// What the low-poly (non-anime) characters wear. Clothes of their own,
// made for these bodies in this look, but worn through the very system
// the anime characters' clothes are: each is a [FacetPart] in
// [FacetParts], in a [PartSlot], painted from [ColorChannel]s, with
// [Colorway]s. What is new is only how it is made: a [LowCut] (its shape
// on the figure, `ps2_garments.dart`) and a [LowPaint] (its picture,
// `ps2_wear_paint.dart`). A new garment is one of each and a line here.
import '../parts.dart';
import 'body_spec.dart';
import 'low_beards.dart';
import 'low_glasses.dart';
import 'low_hairs.dart';
import 'low_more_tops.dart';
import 'low_photo_bottoms.dart';
import 'low_photo_dress_tops.dart';
import 'low_photo_skirts.dart';
import 'low_photo_tops.dart';
import 'low_clear_clothes.dart';
import 'low_punk_bottoms.dart';
import 'low_punk_tops.dart';
import 'low_plain_hairs.dart';
import 'low_hats.dart';
import 'low_bags.dart';
import 'low_belts.dart';
import 'low_jackets.dart';
import 'low_jewellery.dart';
import 'low_scarves.dart';
import 'low_shoes.dart';
import 'low_skirts.dart';
import 'low_strap_tops.dart';
import 'low_strappy_tops.dart';
import 'low_tops.dart';
import 'low_tailored.dart';
import 'low_tied.dart';
import 'low_trousers.dart';
import 'low_under.dart';
import 'ps2_paint.dart';
import 'ps2_shape.dart';

/// A piece of clothing (hair, watch, chain) of the low-poly figures.
class LowPart extends FacetPart {
  LowPart({
    required super.id,
    required super.slot,
    required super.label,
    required this.cut,
    required this.paint,
    required this.own,
    this.names = const {},
    this.listed = true,
    this.picture,
    super.colorways,
  }) : super(fits: bodies, channels: [...own.keys]);

  /// The bodies it is made for: both.
  static const bodies = {'male', 'female'};

  final LowCut cut;
  final LowPaint paint;

  /// The colours it comes in, by [ColorChannel] (ARGB).
  final Map<String, int> own;

  /// What a creator calls its colours, where the channel's usual name
  /// does not say it (a stripe, a print).
  final Map<String, String> names;

  /// Whether a creator offers it (`FacetParts.lowIn`); one that is not is
  /// still worn by a design that names it.
  final bool listed;

  /// The painted cloth it is made of (`LowCloths`), if one.
  final String? picture;

  /// Whether its denim can be painted finer too (`LowBottomPaint.fine`):
  /// the design's choice, `LowCloths.finer`.
  bool get hasFiner => switch (paint) {
    LowBottomPaint(:final fine) => fine,
    _ => false,
  };

  @override
  bool get lowPoly => true;
}

/// Everything a low-poly figure has on: a part to a slot, and the colours
/// changed on it (by [ColorChannel], as `CharacterDesign.colors`).
class LowWear {
  LowWear(
    Map<String, String> worn, [
    this.colors = const {},
    this._finer = false,
  ]) : parts = {
         for (final slot in slots)
           slot: ?FacetParts.lowPart(slot, worn[slot.name]),
       };

  /// [outfit] on the body [sex], with other parts [worn] in some slots (a
  /// slot's name to a part's id; [bare]: nothing there) and the colours
  /// [colors]; [finer]: its jeans in finer denim, where they have it.
  factory LowWear.of(
    ROutfit outfit,
    RealisticSex sex, [
    Map<String, String> worn = const {},
    Map<String, int> colors = const {},
    bool finer = false,
  ]) => LowWear(
    {
      ...outfitParts(outfit, sex),
      for (final e in worn.entries)
        // (An id it does not know, a later version's or the detailed
        // body's, leaves the outfit's own there.)
        if (e.value == bare && !neededOn(sex).contains(e.key) ||
            slots.any(
              (s) => s.name == e.key && FacetParts.lowPart(s, e.value) != null,
            ))
          e.key: e.value,
    },
    colors,
    finer,
  );

  /// The slots there are parts for, as a creator lists them.
  static const slots = [
    PartSlot.hair,
    PartSlot.beard,
    PartSlot.head,
    PartSlot.face,
    PartSlot.top,
    PartSlot.bottom,
    PartSlot.shoes,
    PartSlot.socks,
    PartSlot.neck,
    PartSlot.ears,
    PartSlot.wrists,
    PartSlot.waist,
    PartSlot.back,
    PartSlot.underpants,
    PartSlot.bra,
  ];

  /// The slots that always have something in them on the body [sex] (with
  /// no top or bottoms on, the underwear is what is seen).
  static Set<String> neededOn(RealisticSex sex) => {
    'hair',
    'shoes',
    'underpants',
    if (sex == RealisticSex.female) 'bra',
  };

  /// What [outfit] is made of on the body [sex], a part's id to a slot's
  /// name: the clothes ([lowOutfits]) over plain underwear.
  static Map<String, String> outfitParts(ROutfit outfit, RealisticSex sex) => {
    ...lowOutfits[outfit]!,
    ...sex == RealisticSex.female
        ? const {'underpants': 'low_under_everyday', 'bra': 'low_bra_tshirt'}
        : const {'underpants': 'low_under_trunks'},
  };

  /// The id of nothing worn in a slot.
  static const bare = 'none';

  final Map<PartSlot, LowPart> parts;
  final Map<String, int> colors;
  final bool _finer;

  /// Whether its jeans are painted in finer denim: chosen, and there is
  /// one for them.
  bool get finer => _finer && (parts[PartSlot.bottom]?.hasFiner ?? false);

  LowPart? at(PartSlot slot) => parts[slot];

  /// What shapes the trunk and the legs: the top and the bottoms, or with
  /// none on, the underwear.
  LowPart get top => parts[PartSlot.top] ?? parts[PartSlot.bra] ?? _noTop;

  /// (Under a skirt the legs are bare.)
  LowPart get bottom => skirt == null && parts[PartSlot.bottom] != null
      ? parts[PartSlot.bottom]!
      : parts[PartSlot.underpants]!;

  /// The skirt it has on, if its bottoms are one: a piece of its own
  /// (`low_skirt.dart`).
  LowPart? get skirt => switch (parts[PartSlot.bottom]) {
    final LowPart p when (p.cut as LowBottomCut).skirt != null => p,
    _ => null,
  };
  LowPart get shoes => parts[PartSlot.shoes]!;

  /// (A hat goes on in place of a beanie that is worn as hair: under one
  /// open at the top, a headband or ear defenders, the cropped head the
  /// beanie was on is there.)
  LowPart get hair {
    final worn = parts[PartSlot.hair]!;
    if (!identical(worn.cut, LowHairCut.beanie)) return worn;
    return switch (parts[PartSlot.head]?.cut) {
      LowHatCut(:final shape) when shape.band > 0 || shape.cups =>
        FacetParts.lowPart(PartSlot.hair, 'low_hair_shaved')!,
      _ => worn,
    };
  }

  /// The colour [ch] of [part] as worn: the one chosen, or its own. (A
  /// beard's is the hair's until it has one.)
  int colorOf(LowPart part, String ch) =>
      colors[ch] ??
      (ch == ColorChannel.beard
          ? colors[ColorChannel.hair] ?? hair.own[ColorChannel.hair]
          : null) ??
      part.own[ch]!;

  LowWear._on(this.parts, this.colors, this._finer);

  static bool _clear(LowPart? p) => switch (p?.paint) {
    LowTopPaint(:final look?) =>
      look.beneath != null && look.trims.contains(LowTopTrim.clear),
    LowBottomPaint(:final clear) => clear,
    _ => false,
  };

  /// Whether the piece in [slot] is clear plastic with something of its own
  /// worn under it.
  bool clearAt(PartSlot slot) => _clear(parts[slot]);

  /// What is worn under its clear plastic, each piece of it changed for
  /// the one beneath; null: nothing it has on is clear.
  late final LowWear? beneath = () {
    final top = parts[PartSlot.top], bottom = parts[PartSlot.bottom];
    final t = _clear(top), b = _clear(bottom);
    if (!t && !b) return null;
    int of(LowPart p, String ch) => colors[ch] ?? p.own[ch]!;
    LowPart under(LowPart p, LowCut cut, LowPaint paint, Map<String, int> own) {
      return LowPart(
        id: '${p.id}_beneath_${own.values.join('_')}',
        slot: p.slot,
        label: p.label,
        cut: cut,
        paint: paint,
        own: own,
      );
    }

    final off = {if (t) ...top!.channels, if (b) ...bottom!.channels};
    return LowWear._on(
      {
        ...parts,
        if (t)
          PartSlot.top: () {
            final w = (top!.paint as LowTopPaint).look!.beneath!;
            return under(top, LowTopCut(w.cut), LowTopPaint(w.look), {
              for (final e in w.colors.entries) e.key: of(top, e.value),
            });
          }(),
        if (b)
          PartSlot.bottom: under(
            bottom!,
            LowBottomCut(LowLegCuts.hotShorts, loose: false, rise: 0.04),
            LowBottomPaint(
              const LowTrousers(
                cloth: LowCloth.jersey,
                waist: LowWaist.elastic,
                fade: 0,
              ),
            ),
            {ColorChannel.bottom: of(bottom, ColorChannel.bottomMetal)},
          ),
      },
      {
        for (final e in colors.entries)
          if (!off.contains(e.key)) e.key: e.value,
      },
      _finer,
    );
  }();

  /// The changed colours of what is worn (the others are kept for parts
  /// that use them).
  Map<String, int> get used => {
    for (final p in parts.values)
      for (final ch in p.channels) ch: ?colors[ch],
  };

  /// What tells its shape apart, and its picture.
  String get key => [for (final p in parts.values) p.id].join(' ');
  String get paintKey => '$key $used${finer ? ' finer' : ''}';
}

// A bare chest.
final _noTop = LowPart(
  id: LowWear.bare,
  slot: PartSlot.top,
  label: 'None',
  cut: LowTopCut.bare,
  paint: LowTopPaint.bare(),
  own: const {},
);

/// The ready-made looks: a part to a slot.
const lowOutfits = <ROutfit, Map<String, String>>{
  ROutfit.hoodie: {
    'hair': 'low_hair_beanie',
    'top': 'low_hoodie_raglan',
    'bottom': 'low_jeans_relaxed',
    'shoes': 'low_shoe_skate',
  },
  ROutfit.cropTank: {
    'hair': 'low_hair_ponytail',
    'top': 'low_tank_crop',
    'bottom': 'low_jeans_flared',
    'shoes': 'low_shoe_sneaker',
    'wrists': 'low_wrist_band',
  },
  ROutfit.stripedTee: {
    'hair': 'low_hair_shag',
    'top': 'low_tee_layered',
    'bottom': 'low_jeans_baggy_cuffed',
    'shoes': 'low_shoe_canvas',
    'neck': 'low_neck_two_chains',
    'wrists': 'low_wrist_watch_beads',
  },
};

const _denims = [
  Colorway('Acid lime', {
    ColorChannel.bottom: 0xFF8DAF2E,
    ColorChannel.bottomTrim: 0xFFD9EE8A,
  }),
  Colorway('Grape', {
    ColorChannel.bottom: 0xFF5C3F92,
    ColorChannel.bottomTrim: 0xFFF29AC4,
  }),
  Colorway('Rust', {
    ColorChannel.bottom: 0xFFA8502A,
    ColorChannel.bottomTrim: 0xFF3FB5B0,
  }),
  Colorway('Washed black', {
    ColorChannel.bottom: 0xFF3A3B42,
    ColorChannel.bottomTrim: 0xFF8A8C96,
  }),
];

// (Without cuffs of another colour.)
final _plainDenims = [
  for (final w in _denims)
    Colorway(w.name, {ColorChannel.bottom: w.colors[ColorChannel.bottom]!}),
];

/// The parts, registered with the others (`parts_builtin.dart`).
final lowParts = <LowPart>[
  // ------------------------------------------------------------ hair
  LowPart(
    id: 'low_hair_beanie',
    slot: PartSlot.hair,
    label: 'Beanie, cropped hair',
    cut: LowHairCut.beanie,
    paint: LowHairPaint.beanie,
    own: const {
      ColorChannel.hat: 0xFF35363F,
      ColorChannel.hatAccent: 0xFFB8C7DB,
    },
    names: const {ColorChannel.hat: 'Beanie', ColorChannel.hatAccent: 'Band'},
    colorways: const [
      Colorway('Ember', {
        ColorChannel.hat: 0xFFB8361E,
        ColorChannel.hatAccent: 0xFFFFC23A,
      }),
      Colorway('Pool', {
        ColorChannel.hat: 0xFF14788A,
        ColorChannel.hatAccent: 0xFFF2E82C,
      }),
    ],
  ),
  LowPart(
    id: 'low_hair_shaved',
    slot: PartSlot.hair,
    label: 'Shaved head',
    cut: LowHairCut.bald,
    paint: LowHairPaint.shaved,
    own: const {ColorChannel.hair: 0xFF231C19},
    colorways: _hairs,
  ),
  LowPart(
    id: 'low_hair_bald',
    slot: PartSlot.hair,
    label: 'Bald',
    cut: LowHairCut.bald,
    paint: LowHairPaint.bald,
    own: const {},
    listed: false,
  ),
  LowPart(
    id: 'low_hair_ponytail',
    slot: PartSlot.hair,
    label: 'Ponytail',
    cut: LowHairCut.ponytail,
    paint: LowHairPaint.ponytail,
    own: const {ColorChannel.hair: 0xFF332016},
    colorways: _hairs,
  ),
  LowPart(
    id: 'low_hair_shag',
    slot: PartSlot.hair,
    label: 'Shaggy, over the ears',
    cut: LowHairCut.shag,
    paint: LowHairPaint.shag,
    own: const {ColorChannel.hair: 0xFF231C19},
    colorways: _hairs,
  ),
  // ------------------------------------------------------------ tops
  LowPart(
    id: 'low_hoodie_raglan',
    slot: PartSlot.top,
    label: 'Raglan hoodie',
    cut: LowTopCut.hoodie,
    paint: LowTopPaint.hoodie,
    own: const {
      ColorChannel.top: 0xFFCCCFD4,
      ColorChannel.accent: 0xFF666B78,
      ColorChannel.under: 0xFF21242E,
    },
    names: const {ColorChannel.accent: 'Sleeves', ColorChannel.under: 'Print'},
    colorways: const [
      Colorway('Marigold and violet', {
        ColorChannel.top: 0xFFF0B52E,
        ColorChannel.accent: 0xFF5B3A9E,
        ColorChannel.under: 0xFF2B1747,
      }),
      Colorway('Mint and brick', {
        ColorChannel.top: 0xFF9FDCC0,
        ColorChannel.accent: 0xFFA63D2C,
        ColorChannel.under: 0xFF16403A,
      }),
    ],
  ),
  LowPart(
    id: 'low_tank_crop',
    slot: PartSlot.top,
    label: 'Crop tank',
    cut: LowTopCut.cropTank,
    paint: LowTopPaint.cropTank,
    own: const {ColorChannel.top: 0xFF3D3D46},
    colorways: const [
      Colorway('Tangerine', {ColorChannel.top: 0xFFFF7A1A}),
      Colorway('Jade', {ColorChannel.top: 0xFF1FA987}),
    ],
  ),
  LowPart(
    id: 'low_tee_layered',
    slot: PartSlot.top,
    label: 'Striped tee over long sleeves',
    cut: LowTopCut.layeredTee,
    paint: LowTopPaint.layeredTee,
    own: _teeRed,
    names: const {
      ColorChannel.accent: 'Stripes',
      ColorChannel.under: 'Long sleeves',
      ColorChannel.trim: 'Sleeve print',
    },
    colorways: const [
      Colorway('Red and white', _teeRed),
      Colorway('Lime and violet', {
        ColorChannel.top: 0xFF9BD12E,
        ColorChannel.accent: 0xFF4A2A86,
        ColorChannel.under: 0xFFECE6F6,
        ColorChannel.trim: 0xFF6E3FC0,
      }),
      Colorway('Tangerine and teal', {
        ColorChannel.top: 0xFFF5822A,
        ColorChannel.accent: 0xFF0F6E74,
        ColorChannel.under: 0xFFBFE8E0,
        ColorChannel.trim: 0xFF0F6E74,
      }),
      Colorway('Bubblegum', {
        ColorChannel.top: 0xFFF57FB4,
        ColorChannel.accent: 0xFF7A1F3E,
        ColorChannel.under: 0xFFF7E9A8,
        ColorChannel.trim: 0xFF2E9FD0,
      }),
      Colorway('Night bus', {
        ColorChannel.top: 0xFF27305E,
        ColorChannel.accent: 0xFFF2C230,
        ColorChannel.under: 0xFF8C93A8,
        ColorChannel.trim: 0xFFF2C230,
      }),
    ],
  ),
  // ------------------------------------------------------------ bottoms
  LowPart(
    id: 'low_jeans_relaxed',
    slot: PartSlot.bottom,
    label: 'Faded relaxed jeans',
    cut: LowBottomCut.relaxed,
    paint: LowBottomPaint.relaxed,
    own: const {ColorChannel.bottom: 0xFF6E8AB0},
    colorways: _plainDenims,
  ),
  LowPart(
    id: 'low_jeans_flared',
    slot: PartSlot.bottom,
    label: 'Low flared jeans',
    cut: LowBottomCut.flared,
    paint: LowBottomPaint.flared,
    own: const {ColorChannel.bottom: 0xFF4F7DBF},
    colorways: _plainDenims,
  ),
  LowPart(
    id: 'low_jeans_baggy_cuffed',
    slot: PartSlot.bottom,
    label: 'Baggy jeans, turned-up cuffs',
    cut: LowBottomCut.baggy,
    paint: LowBottomPaint.baggy,
    own: const {
      ColorChannel.bottom: 0xFF3C587A,
      ColorChannel.bottomTrim: 0xFF9DB3C6,
    },
    names: const {ColorChannel.bottomTrim: 'Cuffs'},
    colorways: _denims,
  ),
  ...lowHairs,
  ...lowPlainHairs,
  ...lowBeards,
  ...lowHats,
  ...lowGlasses,
  ...lowTops,
  ...lowStrapTops,
  ...lowJackets,
  ...lowPhotoTops,
  ...lowPhotoDressTops,
  ...lowTrousers,
  ...lowPhotoBottoms,
  ...lowSkirts,
  ...lowPhotoSkirts,
  ...lowUnderwear,
  // ------------------------------------------------------------ shoes
  LowPart(
    id: 'low_shoe_skate',
    slot: PartSlot.shoes,
    label: 'Chunky skate shoes',
    cut: LowShoeCut.skate,
    paint: LowShoePaint.skate,
    own: const {
      ColorChannel.shoe: 0xFF80828F,
      ColorChannel.shoePanel: 0xFF333640,
      ColorChannel.sole: 0xFFF2F2F0,
      ColorChannel.lace: 0xFFF7F7F5,
    },
    colorways: _sneakers,
  ),
  LowPart(
    id: 'low_shoe_sneaker',
    slot: PartSlot.shoes,
    label: 'Slim sneakers',
    cut: LowShoeCut.sneaker,
    paint: LowShoePaint.sneaker,
    own: const {
      ColorChannel.shoe: 0xFFE0E0E3,
      ColorChannel.shoePanel: 0xFF29335C,
      ColorChannel.sole: 0xFFF2F2F0,
      ColorChannel.lace: 0xFFF7F7F5,
    },
    colorways: _sneakers,
  ),
  LowPart(
    id: 'low_shoe_canvas',
    slot: PartSlot.shoes,
    label: 'Canvas low tops',
    cut: LowShoeCut.canvas,
    paint: LowShoePaint.canvas,
    own: _canvasBlack,
    names: const {ColorChannel.shoePanel: 'Line'},
    colorways: const [
      Colorway('Black', _canvasBlack),
      Colorway('Tomato', {
        ColorChannel.shoe: 0xFFD8402A,
        ColorChannel.shoePanel: 0xFF1F2B6A,
        ColorChannel.sole: 0xFFF1EAD8,
        ColorChannel.lace: 0xFFF1EAD8,
      }),
      Colorway('Lagoon', {
        ColorChannel.shoe: 0xFF12858A,
        ColorChannel.shoePanel: 0xFFFF7A1A,
        ColorChannel.sole: 0xFFF6F3EA,
        ColorChannel.lace: 0xFFFFC23A,
      }),
      Colorway('Lilac', {
        ColorChannel.shoe: 0xFFA98CE0,
        ColorChannel.shoePanel: 0xFF4E9A2C,
        ColorChannel.sole: 0xFFF6F3EA,
        ColorChannel.lace: 0xFFCFEF7A,
      }),
    ],
  ),
  ...lowShoes,
  ...lowSocks,
  // ------------------------------------------------------------ on it
  LowPart(
    id: 'low_neck_two_chains',
    slot: PartSlot.neck,
    label: 'Two chains',
    cut: const LowPaintCut(),
    paint: LowNeckPaint.twoChains,
    own: const {
      ColorChannel.metal: 0xFFD5D8DE,
      ColorChannel.pendant: 0xFFD5D8DE,
    },
    names: const {
      ColorChannel.metal: 'Short chain',
      ColorChannel.pendant: 'Long chain',
    },
    colorways: const [
      Colorway('Silver', {
        ColorChannel.metal: 0xFFD5D8DE,
        ColorChannel.pendant: 0xFFD5D8DE,
      }),
      Colorway('Gold', {
        ColorChannel.metal: 0xFFE5B843,
        ColorChannel.pendant: 0xFFE5B843,
      }),
      Colorway('Silver and rose', {
        ColorChannel.metal: 0xFFD5D8DE,
        ColorChannel.pendant: 0xFFE59A86,
      }),
    ],
  ),
  LowPart(
    id: 'low_wrist_band',
    slot: PartSlot.wrists,
    label: 'Wristband',
    cut: LowWristCut.band,
    paint: LowWristPaint.band,
    own: const {ColorChannel.wrist: 0xFF24242B},
    colorways: const [
      Colorway('Hot pink', {ColorChannel.wrist: 0xFFFF4FA3}),
      Colorway('Lemon', {ColorChannel.wrist: 0xFFF2E82C}),
    ],
  ),
  LowPart(
    id: 'low_wrist_watch_beads',
    slot: PartSlot.wrists,
    label: 'Watch and beads',
    cut: LowWristCut.watch,
    paint: LowWristPaint.watch,
    own: _watchSteel,
    names: const {
      ColorChannel.wristMetal: 'Watch',
      ColorChannel.wrist: 'Dial',
      ColorChannel.wrist2: 'Beads',
    },
    colorways: const [
      Colorway('Steel and black', _watchSteel),
      Colorway('Gold and coral', {
        ColorChannel.wristMetal: 0xFFDCB24A,
        ColorChannel.wrist: 0xFF1D5C50,
        ColorChannel.wrist2: 0xFFF26A4E,
      }),
      Colorway('Steel and turquoise', {
        ColorChannel.wristMetal: 0xFFBFC4CB,
        ColorChannel.wrist: 0xFFF08A2C,
        ColorChannel.wrist2: 0xFF23B5B0,
      }),
    ],
  ),
  ...lowJewellery,
  ...lowBelts,
  ...lowTied,
  ...lowBags,
  ...lowScarves,
  ...lowPunkTops,
  ...lowPunkBottoms,
  ...lowMoreTops,
  ...lowStrappyTops,
  ...lowClearClothes,
  ...lowTailored,
];

const _teeRed = {
  ColorChannel.top: 0xFFBE2429,
  ColorChannel.accent: 0xFF43121C,
  ColorChannel.under: 0xFFE9E9EC,
  ColorChannel.trim: 0xFFC03A34,
};
const _canvasBlack = {
  ColorChannel.shoe: 0xFF2A2A2F,
  ColorChannel.shoePanel: 0xFF8E2A2E,
  ColorChannel.sole: 0xFFEDEBE4,
  ColorChannel.lace: 0xFFF4F3EF,
};
const _watchSteel = {
  ColorChannel.wristMetal: 0xFFBFC4CB,
  ColorChannel.wrist: 0xFF9FB09A,
  ColorChannel.wrist2: 0xFF26262B,
};
const _hairs = [
  Colorway('Chestnut', {ColorChannel.hair: 0xFF6A3A1E}),
  Colorway('Straw', {ColorChannel.hair: 0xFFC79A55}),
  Colorway('Cherry', {ColorChannel.hair: 0xFFA01E32}),
  Colorway('Teal', {ColorChannel.hair: 0xFF1B7F86}),
  Colorway('Bleached', {ColorChannel.hair: 0xFFE8DCB8}),
];
const _sneakers = [
  Colorway('Lime and navy', {
    ColorChannel.shoe: 0xFF9BD12E,
    ColorChannel.shoePanel: 0xFF1F2B6A,
  }),
  Colorway('Coral and plum', {
    ColorChannel.shoe: 0xFFF47C5E,
    ColorChannel.shoePanel: 0xFF4A1F5C,
  }),
];
