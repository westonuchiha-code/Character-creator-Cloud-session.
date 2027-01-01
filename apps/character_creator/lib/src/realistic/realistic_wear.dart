/// The Character Creator (non-anime)'s Clothes pages: the Character
/// Creator's own (tabs_wear.dart: a grid of pictures of the character
/// wearing each part, its colourways, a row a colour), told what a
/// realistic design wears. The parts are read from the registry
/// (`FacetParts.lowIn`), so one added there shows here by itself.
library;

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vfx_kit/vfx_kit.dart' show bodyBloods;

import '../blood_layer.dart';
import '../catalog_wear.dart' show partChannelLabel, partChannels;
import '../realistic_moves.dart' show hangArms;
import '../render.dart';
import '../rows.dart';
import '../tabs.dart';
import '../tabs_wear.dart';
import 'realistic_jobs.dart';
import 'realistic_stage.dart' show hangGear;

/// One page of the clothes: a slot, or (null) the whole outfit.
typedef RealisticWearPage = ({String label, PartSlot? slot, Framing framing});

const realisticWearPages = <RealisticWearPage>[
  (label: 'Outfit', slot: null, framing: Framing.full),
  (label: 'Hair', slot: PartSlot.hair, framing: Framing.head),
  (label: 'Beards', slot: PartSlot.beard, framing: Framing.head),
  (label: 'Hats', slot: PartSlot.head, framing: Framing.head),
  (label: 'Glasses', slot: PartSlot.face, framing: Framing.head),
  (label: 'Top', slot: PartSlot.top, framing: Framing.torso),
  (label: 'Bottoms', slot: PartSlot.bottom, framing: Framing.legs),
  (label: 'Shoes', slot: PartSlot.shoes, framing: Framing.feet),
  (label: 'Socks', slot: PartSlot.socks, framing: Framing.legs),
  (label: 'Neck', slot: PartSlot.neck, framing: Framing.neck),
  (label: 'Wrist', slot: PartSlot.wrists, framing: Framing.wrist),
  (label: 'Belt', slot: PartSlot.waist, framing: Framing.hips),
  (label: 'Bag', slot: PartSlot.back, framing: Framing.torso),
  (label: 'Underwear', slot: PartSlot.underpants, framing: Framing.hips),
  (label: 'Bra', slot: PartSlot.bra, framing: Framing.torso),
];

/// [d] as [slot]'s page shows it: underwear without what is worn over it
/// (that stays on the character), socks under shorts, what is on the
/// wrists with short sleeves, belts under a short top.
RealisticDesign uncovered(RealisticDesign d, PartSlot? slot) => switch (slot) {
  PartSlot.underpants => d.copyWith(
    clothes: {...d.clothes, 'top': LowWear.bare, 'bottom': LowWear.bare},
  ),
  PartSlot.bra => d.copyWith(clothes: {...d.clothes, 'top': LowWear.bare}),
  PartSlot.socks when !_bareLegs(d) => d.copyWith(
    clothes: {...d.clothes, 'bottom': 'low_shorts_cutoff'},
  ),
  PartSlot.wrists when _wristsCovered(d) => d.copyWith(
    clothes: {...d.clothes, 'top': 'low_tee_star'},
  ),
  PartSlot.waist when _waistCovered(d) => d.copyWith(
    clothes: {...d.clothes, 'top': 'low_tank_crop'},
  ),
  _ => d,
};

bool _wristsCovered(RealisticDesign d) => switch (d.wear?.top.cut) {
  final LowTopCut c => c.coversWrists,
  _ => false,
};

bool _waistCovered(RealisticDesign d) => switch (d.wear?.top.cut) {
  // (A bag or a tied shirt goes over it.)
  final LowTopCut c =>
    c.overHips && d.wear?.at(PartSlot.waist)?.cut is LowWaistCut,
  _ => false,
};

bool _bareLegs(RealisticDesign d) => switch (d.wear?.bottom.cut) {
  final LowBottomCut c => c.bare,
  _ => true,
};

/// What the shared pages need of a realistic design.
class RealisticWearCtx extends PageCtx<RealisticDesign> {
  RealisticWearCtx({
    required this.design,
    required this.slot,
    required this.look,
    required this.onSet,
    required this.onPreview,
  });
  final RealisticDesign Function() design;

  /// The page's slot (null: the outfit's page).
  final PartSlot? slot;
  final FacetLook look;
  final ValueChanged<RealisticDesign> onSet;
  final ValueChanged<RealisticDesign?> onPreview;

  LowWear get _wear => d.wear!;

  @override
  RealisticDesign get d => design();
  @override
  void set(RealisticDesign next, {String? group}) => onSet(next);
  @override
  void startPreview(RealisticDesign d) => onPreview(d);
  @override
  void endPreview() => onPreview(null);
  @override
  String? blocked(RealisticDesign next) => null;

  @override
  Widget picture(RealisticDesign d, Framing framing) {
    final shown = uncovered(d, slot).emptyHanded;
    // (Its name is not in the picture.)
    final json = shown.copyWith(name: '').toJson();
    // (A picture on it by its number: they are long.)
    final told = {
      ...json,
      if (shown.pictures.isNotEmpty)
        'pictures': {
          for (final e in shown.pictures.entries)
            e.key: '${e.value.length} ${e.value.hashCode}',
        },
    };
    return KeptPicture(
      'realistic|${framing.name}|${look.name}|${jsonEncode(told)}',
      (cache) => _draw(cache, shown, json, framing),
    );
  }

  Future<ui.Image> _draw(
    ThumbCache cache,
    RealisticDesign d,
    Map<String, Object?> json,
    Framing framing,
  ) async {
    final glb = await runInBackground(realisticThumbJob, json);
    return cache.inTurn(() async {
      final model = await loadGltfModel(glb, name: 'picture');
      hangArms(model.node, 24);
      return cache.drawn(model.node, d.spec, framing, look);
    });
  }

  /// A picture of the whole of [d], its gun held ready.
  Widget armed(RealisticDesign d) {
    final json = d.copyWith(name: '').toJson();
    return KeptPicture('realistic|armed|${look.name}|${jsonEncode(json)}', (
      cache,
    ) async {
      final glb = await runInBackground(realisticReadyJob, json);
      return cache.inTurn(() async {
        final model = await loadGltfModel(glb, name: 'picture');
        await hangGear(
          model.node,
          glb,
          d,
          (w) => runInBackground(gearGlbJob, (
            w.copyWith(name: '').toJson(),
            look.index,
          )),
        );
        model.animations[realisticReadyMove]?.apply(0);
        return cache.drawn(model.node, d.spec, Framing.full, look);
      });
    });
  }

  @override
  List<FacetPart> partsIn(PartSlot slot) => FacetParts.lowIn(slot);
  @override
  String? wornIn(PartSlot slot) => _wear.at(slot)?.id;
  @override
  bool canBeBare(PartSlot slot) => !LowWear.neededOn(d.sex).contains(slot.name);

  @override
  RealisticDesign wearingIn(PartSlot slot, String? id) {
    final next = id ?? LowWear.bare;
    // (Back to the outfit's own: nothing to keep.)
    final own = LowWear.outfitParts(d.outfit!, d.sex)[slot.name];
    return d.copyWith(
      clothes: {
        for (final e in d.clothes.entries)
          if (e.key != slot.name) e.key: e.value,
        if (next != (own ?? LowWear.bare)) slot.name: next,
      },
    );
  }

  @override
  Map<String, int> colours([String? scope]) => d.colors;
  @override
  RealisticDesign withColour(String ch, int? c) => d.copyWith(
    colors: {
      for (final e in d.colors.entries)
        if (e.key != ch) e.key: e.value,
      ch: ?c,
    },
  );
  @override
  RealisticDesign withWay(FacetPart part, Colorway way, [String? scope]) =>
      _recoloured(part, way.colors);
  @override
  RealisticDesign withoutWays(FacetPart part) => _recoloured(part, const {});

  RealisticDesign _recoloured(FacetPart part, Map<String, int> to) =>
      d.copyWith(
        colors: {
          for (final e in d.colors.entries)
            if (!part.channels.contains(e.key)) e.key: e.value,
          ...to,
        },
      );

  @override
  int? ownColour(FacetPart part, String ch) =>
      // (A beard is in the hair's colour until it has one.)
      (ch == ColorChannel.beard
          ? d.colors[ColorChannel.hair] ?? _wear.hair.own[ColorChannel.hair]
          : null) ??
      (part as LowPart).own[ch];
  @override
  String colourName(FacetPart part, String ch) =>
      (part as LowPart).names[ch] ?? partChannelLabel(part, ch);
  @override
  bool ownIsFirstWay(FacetPart part) {
    final own = (part as LowPart).own;
    final way = part.colorways.firstOrNull;
    return way != null &&
        partChannels(part).every((c) => (way.colors[c] ?? own[c]) == own[c]);
  }
}

/// The rows of [page].
List<PageRow> realisticWearRows(RealisticWearCtx ctx, RealisticWearPage page) {
  final slot = page.slot;
  if (slot == null) return [..._outfitRows(ctx), ..._bloodRows(ctx)];
  final (row, worn) = slotRow(
    ctx,
    slot,
    title: page.label,
    framing: page.framing,
    list: ctx.partsIn(slot),
  );
  return [
    row,
    // (Which moves it does not suit: EXPORTS.md, Fit markers.)
    ?garmentFitRow(worn, ctx.d.sex.name),
    if (worn != null)
      if (clothesNotWithNote(worn, ctx.d.wear?.parts.values ?? const [])
          case final note?)
        NoteRow(note, warn: true),
    if (slot == PartSlot.underpants || slot == PartSlot.bra)
      NoteRow('Shown without the clothes over it. They stay on.'),
    if (slot == PartSlot.socks)
      NoteRow('Shown under shorts. Long trousers cover them.'),
    if (slot == PartSlot.wrists)
      NoteRow(
        'Shown on a bare wrist. Hoodies, jackets and loose sleeves '
        'cover it.',
      ),
    if (slot == PartSlot.waist)
      NoteRow(
        'Shown under a short top. Long tops cover a belt; long chains hang '
        'out below them. Chains need trousers.',
      ),
    if (worn != null)
      for (final r in partColourRows(ctx, worn))
        // (A picture's stitching and buttons are painted in it.)
        if (!_inPicture(ctx, slot) || !_inPictureOnly.contains(r.id)) r,
    if (worn is LowPart &&
        (slot == PartSlot.bottom ||
            lowTopTakesPicture(worn) ||
            lowShoeTakesPicture(worn)))
      ..._pictureRows(ctx, slot),
  ];
}

// The colours a picture has painted in it (what is dyed is its cloth).
final _inPictureOnly = {
  for (final ch in const [
    ColorChannel.bottomTrim,
    ColorChannel.bottomMetal,
    ColorChannel.trim,
    ColorChannel.accent,
    ColorChannel.shoeShade,
    ColorChannel.sole,
    ...ColorChannel.shoeTrim,
  ])
    'colour:$ch',
};

// Whether the top, the trousers, the skirt or the shoes worn are in a
// painted cloth or a picture.
bool _inPicture(RealisticWearCtx ctx, PartSlot slot) {
  if (slot != PartSlot.bottom &&
      slot != PartSlot.top &&
      slot != PartSlot.shoes) {
    return false;
  }
  final worn = ctx._wear.at(slot);
  return worn != null &&
      LowCloths.of(ctx.d.pictures[_pictureKey(ctx, slot)] ?? worn.picture) !=
          null;
}

// What the picture on what is worn in [slot] is kept under in a design.
String _pictureKey(RealisticWearCtx ctx, PartSlot slot) =>
    slot == PartSlot.bottom && ctx._wear.skirt != null
    ? LowCloths.skirt
    : slot.name;

/// The cloth of the top, the trousers, the skirt or the shoes
/// (`LowCloths`); or a picture of your own on them (`LowTopStrip`,
/// `LowPanels`, `LowSkirtStrip`, `LowShoeStrip`): from the Asset
/// Locker or a file, the template to paint it on, and off again.
List<PageRow> _pictureRows(RealisticWearCtx ctx, PartSlot slot) {
  final key = _pictureKey(ctx, slot), skirt = key == LowCloths.skirt;
  final top = slot == PartSlot.top;
  final shoes = slot == PartSlot.shoes;
  // (A boot's leg does not fit on the shoes' template.)
  final cut = ctx._wear.at(slot)?.cut;
  final tall = cut is LowShoeCut && (cut.shape?.shaft ?? 0) > 0.2;
  final cloths = shoes
      ? LowCloths.shoes
      : top
      ? LowCloths.tops
      : skirt
      ? LowCloths.skirts
      : LowCloths.names;
  // (A finer denim kept from another pair, on one that has none: its own.)
  final finer = !skirt && (ctx._wear.at(slot)?.hasFiner ?? false);
  final kept = ctx.d.pictures[key];
  final now = kept == LowCloths.finer && !finer ? null : kept;
  final on = LowCloths.isOwn(now);
  final made = ctx._wear.at(slot)!.picture ?? LowCloths.plain;
  RealisticDesign cloth(String to) => ctx.d.copyWith(
    pictures: {
      for (final e in ctx.d.pictures.entries)
        if (e.key != key) e.key: e.value,
      if (to != made) key: to,
    },
  );
  return [
    if (cloths.isNotEmpty)
      ChoiceRow(
        'Cloth',
        [
          for (final e in {
            LowCloths.plain: 'Its own paint',
            if (finer) LowCloths.finer: LowCloths.finerName,
            ...cloths,
          }.entries)
            Choice(
              e.value,
              selected: e.key == (now ?? made),
              pick: () => ctx.set(cloth(e.key)),
              preview: () => ctx.startPreview(cloth(e.key)),
            ),
        ],
        endPreview: ctx.endPreview,
        none: 'Your picture',
      ),
    ActionRow(
      skirt || top ? 'Your picture on it' : 'Your picture on them',
      icon: Icons.image_outlined,
      value: on ? 'On' : null,
      key: ValueKey(
        shoes
            ? 'shoes picture'
            : top
            ? 'top picture'
            : skirt
            ? 'skirt picture'
            : 'trousers picture',
      ),
      run: (context) async {
        final locker = Shell.of(context).locker;
        if (!locker.ready && !await locker.connect()) return;
        if (!context.mounted) return;
        final info = await pickFromLocker(
          context,
          locker,
          types: const [AssetType.picture, AssetType.sprite],
        );
        if (info == null || !context.mounted) return;
        final bytes = await locker.read(info);
        if (!context.mounted) return;
        await wearPicture(context, ctx, bytes, slot: slot);
      },
    ),
    ActionRow(
      'Your picture from a file',
      icon: Icons.folder_open_outlined,
      run: (context) async {
        final file = await Shell.of(context).exporter.importFile(const [
          'png',
          'jpg',
          'jpeg',
          'webp',
        ], label: 'Pictures');
        if (file == null || !context.mounted) return;
        await wearPicture(context, ctx, file.$2, slot: slot);
      },
    ),
    if (on)
      ActionRow(
        'Take your picture off',
        icon: Icons.layers_clear_outlined,
        run: (_) => ctx.set(
          ctx.d.copyWith(
            pictures: {
              for (final e in ctx.d.pictures.entries)
                if (e.key != key) e.key: e.value,
            },
          ),
        ),
      ),
    ActionRow(
      'Save the template to paint on',
      icon: Icons.download_outlined,
      run: (context) => Shell.of(context).exporter.exportFile(
        shoes
            ? (tall ? 'boot_template.png' : 'shoe_template.png')
            : top
            ? 'top_template.png'
            : skirt
            ? 'skirt_template.png'
            : 'trousers_template.png',
        shoes
            ? LowShoeStrip.template(tall: tall)
            : top
            ? LowTopStrip.template()
            : skirt
            ? LowSkirtStrip.template()
            : LowPanels.template(),
        mimeType: 'image/png',
      ),
    ),
    NoteRow(
      '${shoes
          ? 'The outer side on the left, the inner side on the right, each '
                'opened up to the line along the top.'
          : skirt
          ? 'One strip all the way round: the front in the middle, the '
                'back at both ends.'
          : 'Front on the left, back on the right.'} '
      '${top ? 'Paint an open jacket\'s gap pure green (0, 255, 0): what is '
                'under it shows there. ' : ''}'
      'Grey cloth takes the colour '
      'above; painted colours stay as they are.',
    ),
  ];
}

/// Puts the picture file [bytes] on what [ctx]'s character wears in [slot]:
/// the trousers or the skirt, the top or the shoes.
Future<void> wearPicture(
  BuildContext context,
  RealisticWearCtx ctx,
  Uint8List? bytes, {
  PartSlot slot = PartSlot.bottom,
}) async {
  final key = _pictureKey(ctx, slot);
  final packed = bytes == null
      ? null
      : await runInBackground(
          slot == PartSlot.shoes
              ? LowShoeStrip.pack
              : slot == PartSlot.top
              ? LowTopStrip.pack
              : key == LowCloths.skirt
              ? LowSkirtStrip.pack
              : LowPanels.pack,
          bytes,
        );
  if (packed == null) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('That is not a picture')));
    }
    return;
  }
  ctx.set(ctx.d.copyWith(pictures: {...ctx.d.pictures, key: packed}));
}

/// The blood on it: which, its colour and how faded (blood_layer.dart).
List<PageRow> _bloodRows(RealisticWearCtx ctx) {
  final now = ctx.d.blood;
  ChoiceRow row(
    String label,
    Iterable<BloodWear?> all,
    String Function(BloodWear?) name,
    bool Function(BloodWear?) on,
  ) => ChoiceRow(label, [
    for (final b in all)
      Choice(
        name(b),
        selected: on(b),
        pick: () => ctx.set(ctx.d.copyWith(blood: () => b)),
        preview: () => ctx.startPreview(ctx.d.copyWith(blood: () => b)),
      ),
  ], endPreview: ctx.endPreview);
  return [
    row(
      'Blood',
      [
        null,
        for (final b in bodyBloods)
          now?.copyWith(look: b.id) ?? BloodWear(b.id),
      ],
      bloodLabel,
      (b) => b?.look == now?.look,
    ),
    if (now != null) ...[
      row(
        'Blood colour',
        [
          for (final t in bodyBloodTints)
            for (final dried in [false, true])
              now.copyWith(colour: t.id, dried: dried),
        ],
        bloodColourLabel,
        (b) => b!.colour == now.colour && b.dried == now.dried,
      ),
      row(
        'Blood fade',
        [for (final o in bloodFadeSteps) now.copyWith(opacity: o)],
        bloodFadeLabel,
        (b) => b!.opacity == now.opacity,
      ),
    ],
  ];
}

List<PageRow> _outfitRows(RealisticWearCtx ctx) {
  final d = ctx.d;
  final asMade = d.clothes.isEmpty && d.colors.isEmpty;
  RealisticDesign whole(ROutfit o) =>
      d.copyWith(outfit: () => o, clothes: const {}, colors: const {});
  return [
    optRow(
      ctx,
      'Outfit',
      [
        for (final o in ROutfit.values)
          Opt(o.label, whole(o), asMade && d.outfit == o),
      ],
      framing: Framing.full,
      none: 'Your mix (${d.outfit!.label})',
    ),
    if (!asMade)
      ActionRow(
        'Outfit as it comes',
        icon: Icons.restart_alt,
        run: (_) => ctx.set(whole(ctx.d.outfit!)),
      ),
  ];
}
