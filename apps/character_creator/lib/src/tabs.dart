import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' show imageFromArgb;
import 'package:material_ui/material_ui.dart';

import 'brush_clips.dart' show brushSizeOf;
import 'gun_clips.dart' show gunOf;
import 'catalog.dart';
import 'catalog_wear.dart'
    show
        armourInGlassOf,
        ownLooksLikeFirstColourway,
        partChannelLabel,
        requiredChannels,
        resetColours,
        steelOfGlass,
        wearing,
        wearsGlassArmour;
import 'controller.dart';
import 'library.dart';
import 'mood_preview.dart';
import 'mood_thumbs.dart';
import 'moves/gear_moves.dart' show designLoadout;
import 'moves/moves_emotion.dart' show emotionMoveOf;
import 'moves_picker.dart';
import 'render.dart';
import 'weapons/weapon_controller.dart';
import 'weapons/weapon_render.dart';
import 'rows.dart';
import 'tabs_gear.dart';
import 'tabs_prints.dart';
import 'tabs_wear.dart';

part 'tabs_face.dart';
part 'tabs_mood.dart';

/// What the pages' rows need of the character on show, whichever creator
/// it is made in ([D]: its design): how to change it, show an option on
/// it, picture it, and what it wears in a slot in which colours.
abstract class PageCtx<D> {
  D get d;
  void set(D next, {String? group});

  /// Shows [d] on the big model without choosing it, until [endPreview].
  void startPreview(D d);
  void endPreview();

  /// Why [next] cannot be chosen (null: it can).
  String? blocked(D next);

  /// A picture of [d], framed as [framing].
  Widget picture(D d, Framing framing);

  /// The parts [slot] can hold, the id of the one worn there (null:
  /// none), and [d] with [id] there.
  List<FacetPart> partsIn(PartSlot slot);
  String? wornIn(PartSlot slot);
  D wearingIn(PartSlot slot, String? id);

  /// Whether [slot] can have nothing in it.
  bool canBeBare(PartSlot slot) => true;

  /// The colours chosen (for the clothes of [scope] alone).
  Map<String, int> colours([String? scope]);

  /// [d] with the colour [c] on the channel [ch] (null: its own again),
  /// in the colourway [way], and with [part] in its own colours.
  D withColour(String ch, int? c);
  D withWay(FacetPart part, Colorway way, [String? scope]);
  D withoutWays(FacetPart part);

  /// Whether [ch] always has a colour chosen (it cannot be a part's own).
  bool alwaysChosen(String ch) => false;

  /// The colour [part] has on [ch] while none is chosen, where known.
  int? ownColour(FacetPart part, String ch) => null;

  /// What [part] calls its colour [ch].
  String colourName(FacetPart part, String ch) => partChannelLabel(part, ch);

  /// Whether [part] in its own colours looks like its first colourway.
  bool ownIsFirstWay(FacetPart part) => false;
}

/// What a tab's page needs: the character, how to change it, the look
/// its pictures are drawn in.
class TabCtx extends PageCtx<CharacterDesign> {
  TabCtx(
    this.controller,
    this.look, {
    this.onBackView,
    this.library,
    this.onLoaded,
    this.onRename,
    this.onRandomAll,
    this.weapons,
    this.weaponThumbs,
    this.onLockerWeapon,
  });
  final CreatorController controller;
  final FacetLook look;

  /// The characters saved on this device.
  final CharacterLibrary? library;

  /// Asks the preview to look at the back (back prints).
  final ValueChanged<bool>? onBackView;

  /// Told when a character is picked on the Start page: one of [library]'s
  /// (saving it again replaces that save), or null for an Origin (a new
  /// character, saved as a new one).
  final ValueChanged<CharacterDesign?>? onLoaded;

  /// Asks for a new name (the on-screen keyboard with a controller).
  final VoidCallback? onRename;

  /// Shuffles the whole character.
  final VoidCallback? onRandomAll;

  /// The weapons saved on this device (the Gear page), what pictures
  /// them, and how to pick one from the Asset Locker.
  final WeaponLibrary? weapons;
  final WeaponThumbs? weaponThumbs;
  final VoidCallback? onLockerWeapon;

  @override
  CharacterDesign get d => controller.design;
  @override
  void set(CharacterDesign next, {String? group}) =>
      controller.set(next, group: group);

  @override
  void startPreview(CharacterDesign d) => controller.startPreview(d);
  @override
  void endPreview() => controller.endPreview();
  @override
  String? blocked(CharacterDesign next) => blockedNote(controller.design, next);
  @override
  Widget picture(CharacterDesign d, Framing framing) =>
      CharThumb(design: d, framing: framing, look: look);

  @override
  List<FacetPart> partsIn(PartSlot slot) => partsFor(d, slot);
  @override
  String? wornIn(PartSlot slot) => d.accessories[slot];
  @override
  CharacterDesign wearingIn(PartSlot slot, String? id) => wearing(d, slot, id);

  @override
  Map<String, int> colours([String? scope]) =>
      scope == null ? d.colors : d.colorsIn(scope);
  @override
  CharacterDesign withColour(String ch, int? c) =>
      c == null ? withoutColors(d, [ch]) : withColors(d, {ch: c});
  @override
  CharacterDesign withWay(FacetPart part, Colorway way, [String? scope]) =>
      scope == null
      ? withColorway(d, way)
      : withScopedColors(d, scope, way.colors);
  @override
  CharacterDesign withoutWays(FacetPart part) => resetColours(d, part);
  @override
  bool alwaysChosen(String ch) => requiredChannels.contains(ch);
  @override
  bool ownIsFirstWay(FacetPart part) =>
      ownLooksLikeFirstColourway.contains(part.id);
}

/// One page of a category: what it is called, where the camera goes for
/// it, and its rows.
class SubTab {
  const SubTab(
    this.label,
    this.framing,
    this.rows, {
    this.orbit = false,
    this.shuffle,
  });
  final String label;
  final Framing framing;
  final bool orbit;
  final List<PageRow> Function(TabCtx ctx) rows;

  /// What "randomise this" changes here.
  final Shuffle? shuffle;
}

/// A category of the top bar, with its pages.
class Category {
  const Category(this.id, this.label, this.icon, this.subs, this.shuffle);
  final String id, label;
  final IconData icon;
  final List<SubTab> subs;
  final Shuffle shuffle;
}

final List<Category> categories = [
  Category('presets', 'Start', Icons.groups_2_outlined, [
    SubTab('Origins', Framing.full, _origins),
  ], Shuffle.all),
  Category('body', 'Body', Icons.accessibility_new, [
    SubTab('Type', Framing.full, _bodyType),
    SubTab('Shape', Framing.full, _bodyShape),
    SubTab('Skin', Framing.face, _skin),
  ], Shuffle.body),
  Category('face', 'Face', Icons.face_retouching_natural, [
    ...faceSubTabs,
    SubTab('Mood', Framing.face, _moodPage),
  ], Shuffle.face),
  Category('hair', 'Hair', Icons.content_cut, [
    SubTab('Style', Framing.head, _hairStyle, orbit: true),
    SubTab('Colour', Framing.head, _hairColour, orbit: true),
  ], Shuffle.hair),
  Category('clothes', 'Clothes', Icons.checkroom, [
    SubTab('Top', Framing.torso, _top),
    SubTab('Jacket', Framing.torso, jacketPage),
    SubTab('Bottoms', Framing.legs, _bottoms),
    SubTab('Shoes', Framing.feet, _shoes),
    SubTab('Socks', Framing.feet, _socks),
  ], Shuffle.clothes),
  Category('outfits', 'Outfits', Icons.style_outlined, [
    SubTab('Looks', Framing.full, _outfits),
    SubTab('Street JP', Framing.full, _streetJp),
    SubTab('Wizards', Framing.full, _wizards),
  ], Shuffle.clothes),
  // (New categories go after these: tests and shots count from the left.)
  ...wearCategories,
  ...printCategories,
  ...gearCategories,
  // (How the character is shown, not part of it: see moves_picker.dart.)
  Category('moves', 'Moves', Icons.directions_run, [
    SubTab(
      'Moves',
      Framing.full,
      (ctx) => movesRows(
        loadout: designLoadout(ctx.d),
        controller: ctx.controller,
        brush: brushSizeOf(ctx.d),
        gun: gunOf(ctx.d),
        stick: holdsStick(ctx.d),
      ),
    ),
    SubTab('Pose', Framing.full, (ctx) => poseRows(ctx.d, ctx.look)),
  ], Shuffle.all),
];

// ------------------------------------------------------------ helpers

/// An option of a row: what choosing it makes, and whether it is on.
class Opt<D> {
  const Opt(
    this.label,
    this.result,
    this.selected, {
    this.art,
    this.tip,
    this.swatch,
  });
  final String label;
  final D result;
  final bool selected;

  /// A picture of its own (a print), in place of the character.
  final Widget? art;
  final String? tip;

  /// A colour shown by its name (a colourway, a metal).
  final int? swatch;
}

/// A row choosing one of [opts]: left and right step through them, A
/// opens a grid of pictures of the character wearing each ([framing]),
/// and the cursor on a picture shows it on the big model. [pictures]
/// false: a grid of names.
ChoiceRow optRow<D>(
  PageCtx<D> ctx,
  String label,
  List<Opt<D>> opts, {
  Framing framing = Framing.full,
  bool pictures = true,
  String? group,
  double tile = 1,
  String? id,
  String? help,
  String none = '—',
  ChoiceKind kind = ChoiceKind.one,
  ValueChanged<Opt<D>>? onPicked,
}) => ChoiceRow(
  label,
  [
    for (final o in opts)
      Choice(
        o.label,
        selected: o.selected,
        tip: o.tip,
        swatch: o.swatch,
        blocked: o.selected || kind != ChoiceKind.one
            ? null
            : () => ctx.blocked(o.result),
        pick: () {
          ctx.set(o.result, group: group);
          onPicked?.call(o);
        },
        preview: () => ctx.startPreview(o.result),
        picture: !pictures
            ? null
            : () => o.art ?? ctx.picture(o.result, framing),
      ),
  ],
  id: id,
  help: help,
  none: none,
  kind: kind,
  tile: tile,
  endPreview: ctx.endPreview,
);

/// A row choosing a colour: [result] is the design with colour c (null:
/// none).
ColourRow colourRow<D>(
  PageCtx<D> ctx,
  String label,
  int? value,
  List<(String, int)> palette,
  D Function(int? c) result, {
  bool allowNone = false,
  String noneLabel = 'Auto',
  String? group,
  String? id,
  String? help,
  List<int> others = const [],
  int? noneShows,
  bool custom = true,
}) => ColourRow(
  label,
  value: value,
  noneShows: noneShows,
  palette: palette,
  allowNone: allowNone,
  noneLabel: noneLabel,
  others: others,
  custom: custom,
  id: id,
  help: help,
  onPick: (c) => ctx.set(result(c), group: group),
  onPreview: (c) => ctx.startPreview(result(c)),
  endPreview: ctx.endPreview,
);

/// A row for one colour channel of the design.
ColourRow channelRow(
  TabCtx ctx,
  String ch, {
  String? label,
  List<(String, int)>? palette,
  bool allowNone = false,
  String noneLabel = 'Auto',
  String? scope,
  String? help,
}) => colourRow(
  ctx,
  label ?? channelLabel(ch),
  scope == null
      ? ctx.d.colors[ch]
      // (Where "its own colour" is a choice, a slot without a colour of
      // its own shows that, not the colour it takes from the outfit:
      // otherwise the first press right "chose" what was on already.)
      : allowNone
      ? switch (ctx.d.colors[ColorScope.key(scope, ch)]) {
          0 || null => null,
          final int c => c,
        }
      : ctx.d.colorsIn(scope)[ch],
  palette ?? clothPalette,
  noneShows: scope == null ? null : ctx.d.colors[ch],
  (c) => scope != null
      ? withScopedColors(ctx.d, scope, {ch: c})
      : c == null
      ? withoutColors(ctx.d, [ch])
      : withColors(ctx.d, {ch: c}),
  allowNone: allowNone,
  noneLabel: noneLabel,
  id: 'colour:$ch',
  help: help,
);

/// A row of ready-made colourings of [part] (null if it has none).
ChoiceRow? colourwayRow<D>(
  PageCtx<D> ctx,
  FacetPart? part, {
  String label = 'Colourway',
  String? none,
  String? scope,
  bool ownIsFirst = false,
  Set<String> skip = const {},
}) {
  if (part == null || part.colorways.isEmpty) return null;
  final set = ctx.colours(scope);
  // (A part that looks like its first colourway while nothing is set.)
  final own = ownIsFirst && !part.channels.any(set.containsKey);
  final now = own ? {...set, ...part.colorways.first.colors} : set;
  final ways = [
    for (final c in part.colorways)
      skip.isEmpty
          ? c
          : Colorway(c.name, {
              for (final e in c.colors.entries)
                if (!skip.contains(e.key)) e.key: e.value,
            }),
  ];
  return optRow(
    ctx,
    label,
    [
      for (final c in ways)
        Opt(
          c.name,
          ctx.withWay(part, c, scope),
          c.colors.entries.every((e) => now[e.key] == e.value),
          swatch: c.colors.values.firstOrNull,
        ),
    ],
    pictures: false,
    none: none ?? 'Your mix',
    id: 'colourway:${part.id}',
  );
}

/// The colour rows of [part], and its ready-made colourways.
/// They change [scope]'s clothes alone (see `ColorScope`).
List<PageRow> _partColours(TabCtx ctx, FacetPart? part, String scope) {
  if (part == null) return const [];
  return [
    ?colourwayRow(ctx, part, scope: scope),
    for (final ch in part.channels)
      if (ch != ColorChannel.skin)
        channelRow(
          ctx,
          ch,
          scope: scope,
          help: switch (ch) {
            ColorChannel.bottomMetal =>
              'Buttons, rivets and buckles: some tops cover those at the '
                  'waist and on a bib.',
            ColorChannel.bottomTrim =>
              'Stitching, bands and drawstrings: some tops cover those at '
                  'the waist.',
            _ => null,
          },
        ),
  ];
}

/// Whether [p] has the photo finishes (the wardrobe's clothes do, but
/// for [paintedOnly]).
bool hasFinish(FacetPart? p) =>
    p != null &&
    !paintedOnly.contains(p.id) &&
    (wardrobeParts.contains(p) || p.defaultFinish != FabricFinish.painted);

/// The wardrobe's clothes that look the same in every finish (their
/// painters draw no cloth texture), so they have no Finish row.
/// (test/wear_test.dart checks the list against the painted pages.)
const paintedOnly = {
  'jacket_clear_vinyl',
  'knit_crewneck_chunky',
  'shirt_chambray_button',
  'top_tube',
  'top_crop_tank',
  'top_tied_shirt',
  'jacket_crop_moto',
  'skirt_plaid_mini',
  'shoe_skate_puffy',
  'shoe_grind_plate',
  'shoe_heel_wheel',
  'shoe_skate_suede_low',
  'shoe_skate_mid',
  'shoe_runner_chunky_2k',
  'shoe_platform_hi_quilted',
  'under_bra',
  'under_vest',
  'under_briefs',
  // (Sequins cover the whole cloth; button shirts draw their own weave;
  // heels are painted; the long coat and the moto jacket draw no cloth
  // texture; armour is metal and leather.)
  'jacket_track_sequin',
  'pants_track_sequin',
  'shirt_short_button',
  'shirt_short_button_pen',
  'shirt_flannel_tied',
  'shoe_heel_low',
  'coat_long',
  'armour_breastplate',
  'armour_breastplate_pauldrons',
  'armour_leather_cuirass',
  'armour_half_plate',
  'armour_breastplate_glass',
  'armour_breastplate_pauldrons_glass',
  'armour_half_plate_glass',
  'armour_tassets',
  'armour_tassets_mail',
  'armour_tassets_leather',
  // (Waistcoats draw their own cloth and knit.)
  'vest_waistcoat_stars',
  'vest_knit_argyle',
  'vest_caped',
};

/// The Finish row of the clothes in finish slot [slot] ('top', 'outer',
/// 'bottom', 'shoes').
PageRow finishRow(TabCtx ctx, String slot) {
  // (The part's own finish is left unset, so it still follows the part
  // when another is put on.)
  final rest = {...ctx.d.finishes}..remove(slot);
  final own = ctx.d.copyWith(finishes: rest).finishIn(slot);
  return optRow(
    ctx,
    'Finish',
    [
      for (final (f, label) in const [
        (FabricFinish.painted, 'Painted'),
        (FabricFinish.photo, 'Photo'),
        (FabricFinish.redraw, 'Redraw'),
      ])
        Opt(
          label,
          ctx.d.copyWith(finishes: f == own ? rest : {...rest, slot: f}),
          ctx.d.finishIn(slot) == f,
        ),
    ],
    pictures: false,
    id: 'finish:$slot',
    help: 'How the cloth is drawn: flat paint, a photo texture, or redrawn.',
  );
}

FaceDesign _face(FaceDesign f, Map<String, Object?> changes) {
  final j = f.toJson();
  changes.forEach((k, v) => v == null ? j.remove(k) : j[k] = v);
  return FaceDesign.fromJson(j);
}

CharacterDesign _withFace(CharacterDesign d, Map<String, Object?> changes) =>
    d.copyWith(face: _face(d.face, changes));

/// Options from a list of face features (null: the style's own).
/// [piercing]: the one worn, kept when another plain style is picked
/// (`style+piercing`; the style's own with it is the piercing's own
/// style), so stepping away and back gives the same face.
List<Opt<CharacterDesign>> _featureOpts(
  TabCtx ctx,
  List<FaceFeature> list,
  String key,
  String? current, {
  String? defaultLabel,
  String? piercing,
  bool offFirst = false,
}) {
  // (A piercing has nothing to go in on a part that is off: it is put
  // aside, `kept['face.<key>.piercing']`, and comes back with the part.)
  final aside = ctx.d.kept['face.$key.piercing'];
  final ring = piercing ?? aside;
  String? pierced(String? plain) => ring == null || plain == 'none'
      ? plain
      : plain == null
      ? ring
      : '$plain+$ring';
  // (A style picked here is the one now: none put aside by a piercing,
  // see _piercings, comes back over it.)
  CharacterDesign pick(String? plain) {
    final d = _withFace(ctx.d, {key: pierced(plain)});
    return d.copyWith(
      kept: {
        for (final e in d.kept.entries)
          if (e.key != 'face.$key' && e.key != 'face.$key.piercing')
            e.key: e.value,
        if (plain == 'none' && ring != null) 'face.$key.piercing': ring,
      },
    );
  }

  final opts = [
    if (defaultLabel != null) Opt(defaultLabel, pick(null), current == null),
    for (final f in list) Opt(f.label, pick(f.id), current == f.id),
  ];
  // ("None" first, where the part can be off.)
  return [
    if (offFirst) ...opts.where((o) => o.label == 'None'),
    ...opts.where((o) => !offFirst || o.label != 'None'),
  ];
}

// ------------------------------------------------------------ start

List<PageRow> _origins(TabCtx ctx) {
  final d = ctx.d;
  String key(CharacterDesign x) => jsonEncode(x.toJson());
  final now = key(d);
  final opts = [
    for (final (name, base) in [
      ('Juno', junoDesign),
      ('Kei', keiDesign),
      ('Bo', boDesign),
    ])
      Opt(
        name,
        base.copyWith(name: name),
        now == key(base.copyWith(name: name)),
      ),
    for (var seed = 1; seed <= 9; seed++)
      if (CharacterDesign.random(seed * 7 + 3).copyWith(name: 'Rookie $seed')
          case final r)
        // (Shown as chosen while it is worn as it came, so left and
        // right step on from it.)
        Opt('Random $seed', r, now == key(r)),
  ];
  final mine = ctx.library?.items ?? const <CharacterDesign>[];
  return [
    if (ctx.onRename != null)
      ActionRow(
        'Name',
        icon: Icons.edit_outlined,
        value: d.name,
        key: const Key('nameRow'),
        run: (_) => ctx.onRename!(),
      ),
    if (mine.isNotEmpty)
      optRow(
        ctx,
        'My characters',
        [for (final c in mine) Opt(c.name, c, now == key(c))],
        tile: 1.1,
        none: 'Pick one…',
        onPicked: (o) => ctx.onLoaded?.call(o.result),
      ),
    optRow(
      ctx,
      'Origin',
      opts,
      tile: 1.1,
      none: 'Your own',
      onPicked: (_) => ctx.onLoaded?.call(null),
      help: 'Start from a ready-made character, then change anything.',
    ),
    optRow(
      ctx,
      'Cast',
      [for (final c in castDesigns) Opt(c.name, c, now == key(c))],
      tile: 1.1,
      none: 'Your own',
      onPicked: (_) => ctx.onLoaded?.call(null),
      help: 'Characters styled after sodas: start from one, then change anything.',
    ),
    if (ctx.onRandomAll != null)
      ActionRow(
        'Randomise everything',
        icon: Icons.casino_outlined,
        run: (_) => ctx.onRandomAll!(),
      ),
  ];
}

// ------------------------------------------------------------ body

List<PageRow> _bodyType(TabCtx ctx) {
  final d = ctx.d;
  final opts = [
    for (final b in FacetParts.inSlot(PartSlot.body))
      Opt(b.label, withBody(d, b.id), d.body == b.id),
  ];
  return [
    optRow(ctx, 'Body', opts, tile: 1.2),
    ..._npcNote(d),
    ..._skinRows(ctx),
  ];
}

/// The note on a small or far-stretched body (nothing is locked).
List<PageRow> _npcNote(CharacterDesign d) => [
  if (bodyUseExtras(d.toJson()) != null) NoteRow(npcBodyNote),
];

List<PageRow> _bodyShape(TabCtx ctx) {
  final p = ctx.d.proportions;
  final t = ctx.d.tweaks;
  Proportions with_(String k, double v) =>
      Proportions.fromJson({...p.toJson(), k: v});
  return [
    for (final (label, key, value) in [
      ('Height', 'height', p.height),
      ('Head', 'head', p.head),
      ('Legs', 'legs', p.legs),
      ('Shoulders', 'shoulders', p.shoulders),
      ('Build', 'build', p.build),
    ])
      NumberRow(
        label,
        value: value,
        min: Proportions.min,
        max: Proportions.max,
        format: (v) => '${(v * 100).round()}%',
        onChanged: (v) => ctx.set(
          ctx.d.copyWith(proportions: with_(key, v)),
          group: 'prop.$key',
        ),
      ),
    ..._npcNote(ctx.d),
    HeadingRow('Part by part'),
    for (final id in BodyTweaks.ids)
      NumberRow(
        BodyTweaks.labels[id]!,
        id: 'tweak.$id',
        value: t[id],
        min: BodyTweaks.min,
        max: BodyTweaks.max,
        rest: 0,
        onChanged: (v) => ctx.set(
          ctx.d.copyWith(tweaks: t.withValue(id, _snapTweak(v))),
          group: 'tweak.$id',
        ),
      ),
    ActionRow(
      'Parts as measured',
      icon: Icons.restart_alt,
      run: (_) => ctx.set(ctx.d.copyWith(tweaks: const BodyTweaks())),
      help: 'Every part back to the body type\'s own shape.',
    ),
    ActionRow(
      'As measured',
      icon: Icons.restart_alt,
      run: (_) => ctx.set(
        ctx.d.copyWith(
          proportions: const Proportions(),
          tweaks: const BodyTweaks(),
        ),
      ),
      help: 'Every proportion and part back to the body type\'s own.',
    ),
  ];
}

/// A part slider's value on its step (so stepping back lands on 0).
double _snapTweak(double v) => (v * 10).round() / 10;

List<PageRow> _skinRows(TabCtx ctx) {
  final natural = [
    for (final t in skinTones)
      if (t.human) (t.label, t.color),
  ];
  final odd = [
    for (final t in skinTones)
      if (!t.human) (t.label, t.color),
  ];
  CharacterDesign skin(int? c) =>
      withColors(ctx.d, {ColorChannel.skin: c ?? natural.first.$2});
  final cur = ctx.d.colors[ColorChannel.skin];
  return [
    colourRow(
      ctx,
      'Skin tone',
      cur,
      natural,
      skin,
      group: 'skin',
      others: [for (final o in odd) o.$2],
      id: 'skin',
    ),
    colourRow(
      ctx,
      'Fantasy skin',
      cur,
      odd,
      skin,
      others: [for (final n in natural) n.$2],
      id: 'fantasy',
    ),
  ];
}

const _blushSwatches = <(String, int)>[
  ('Pink', 0xFFFF8C9C),
  ('Rose', 0xFFFF6E8A),
  ('Coral', 0xFFE8705A),
  ('Berry', 0xFFD8607A),
  ('Peach pink', 0xFFFFA0B4),
  ('Mauve', 0xFFC86A8C),
];

List<PageRow> _skin(TabCtx ctx) => [
  ..._skinRows(ctx),
  channelRow(
    ctx,
    ColorChannel.blush,
    palette: _blushSwatches,
    allowNone: true,
    noneLabel: 'From the skin',
  ),
];

// ------------------------------------------------------------ face
// (The face's pages are in tabs_face.dart.)

String _words(String name) => name
    .replaceAllMapped(RegExp('([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
    .replaceFirstMapped(RegExp('^.'), (m) => m[0]!.toUpperCase());

// ------------------------------------------------------------ hair

List<(String, int)> get _hairPalette => [
  for (final c in hairColorways) (c.name, c.colors[ColorChannel.hair]!),
];

/// The hair colour: picking one of the colourways' colours puts on that
/// colourway (its light and roots too).
ColourRow _hairColourRow(TabCtx ctx) => colourRow(
  ctx,
  'Hair colour',
  ctx.d.colors[ColorChannel.hair],
  _hairPalette,
  (c) {
    final way = hairColorways.where((w) => w.colors[ColorChannel.hair] == c);
    return way.isEmpty
        ? withColors(ctx.d, {ColorChannel.hair: c ?? 0xFF2A2226})
        : withColorway(ctx.d, way.first);
  },
  id: 'hairColour',
);

List<PageRow> _hairStyle(TabCtx ctx) {
  final d = ctx.d;
  // (Bald, the "no hair", first.)
  final opts = [
    for (final h in [
      ...partsFor(d, PartSlot.hair).where((h) => h.id == 'baldShadow'),
      ...partsFor(d, PartSlot.hair).where((h) => h.id != 'baldShadow'),
    ])
      Opt(
        h.label,
        d.copyWith(
          hair: h.id,
          face: _face(d.face, {'ears': (h as HairPart).sidePaint}),
        ),
        d.hair == h.id,
      ),
  ];
  return [
    optRow(ctx, 'Hair', opts, framing: Framing.head),
    _hairColourRow(ctx),
  ];
}

List<PageRow> _hairColour(TabCtx ctx) {
  final d = ctx.d;
  final hair = d.colors[ColorChannel.hair] ?? 0xFF2A2226;
  final (h, s, v) = toHsv(hair);
  CharacterDesign mix(double h, double s, double v) =>
      withColors(ctx.d, {ColorChannel.hair: fromHsv(h, s, v)});
  return [
    optRow(
      ctx,
      'Colourway',
      [
        for (final c in hairColorways)
          Opt(
            c.name,
            withColorway(d, c),
            c.colors.entries.every((e) => d.colors[e.key] == e.value),
            swatch: c.colors[ColorChannel.hair],
          ),
      ],
      pictures: false,
      none: 'Your mix',
    ),
    HeadingRow('Mix your own'),
    NumberRow(
      'Hue',
      value: h,
      min: 0,
      max: 359.9,
      steps: 36,
      format: (x) => '${x.round()}°',
      onChanged: (x) => ctx.set(mix(x, s, v), group: 'hair.h'),
    ),
    NumberRow(
      'Colour',
      value: s,
      min: 0,
      max: 1,
      format: (x) => '${(x * 100).round()}%',
      onChanged: (x) => ctx.set(mix(h, x, v), group: 'hair.s'),
    ),
    NumberRow(
      'Light',
      value: v,
      min: 0.05,
      max: 1,
      format: (x) => '${(x * 100).round()}%',
      onChanged: (x) => ctx.set(mix(h, s, x), group: 'hair.v'),
    ),
    // (A shaved head's shadow has no light in it.)
    if (d.hair != 'baldShadow')
      channelRow(
        ctx,
        ColorChannel.hairLight,
        palette: const [
          ('White', 0xFFFFFFFF),
          ('Lime', 0xFFF2FF8A),
          ('Pink', 0xFFFF9CF0),
          ('Mint', 0xFFD8FFF0),
          ('Sky', 0xFF7CD8FF),
          ('Gold', 0xFFFFD84A),
        ],
        allowNone: true,
        noneLabel: 'None',
      ),
    channelRow(
      ctx,
      ColorChannel.hairRoots,
      palette: [
        for (final c in hairColorways.take(8))
          (c.name, c.colors[ColorChannel.hair]!),
      ],
      allowNone: true,
      noneLabel: 'No roots',
    ),
  ];
}

// ------------------------------------------------------------ clothes

List<PageRow> _top(TabCtx ctx) {
  final d = ctx.d;
  final opts = [
    // (Glass armour is picked under Made of; its metal one stays picked.)
    for (final t in partsFor(d, PartSlot.top))
      if (!(t is TopPart && t.glass))
        Opt(
          t.label,
          withTop(d, t.id),
          d.top == t.id || steelOfGlass(d.top) == t.id,
        ),
  ];
  final part = FacetParts.top(d.top);
  return [
    optRow(ctx, 'Top', opts, framing: Framing.torso),
    if (armourInGlassOf(d, top: true) != null) ...[
      armourGlassRow(ctx, top: true),
      if (d.outer != null && wearsGlassArmour(d, top: true))
        NoteRow(
          'A jacket is worn over it: the glass shows only with no jacket.',
        ),
    ],
    if (d.outer != null &&
        !d.outerOpen &&
        !(FacetParts.top(d.outer)?.isClear ?? false) &&
        !(FacetParts.top(d.outer)?.overTop ?? false))
      NoteRow(
        'A jacket is zipped over it: wear the jacket open (Jacket page) '
        'to see the top.',
      ),
    ?garmentFitRow(part, 'anime'),
    ..._partColours(ctx, part, ColorScope.top),
    if (hasFinish(part)) finishRow(ctx, 'top'),
  ];
}

List<PageRow> _bottoms(TabCtx ctx) {
  final d = ctx.d;
  final opts = [
    for (final b in partsFor(d, PartSlot.bottom))
      Opt(b.label, repair(d.copyWith(bottom: b.id)), d.bottom == b.id),
  ];
  final part = FacetParts.bottom(d.bottom);
  return [
    optRow(ctx, 'Bottoms', opts, framing: Framing.legs),
    ?garmentFitRow(part, 'anime'),
    // (Tassets of plates: those plates in glass. Leather stays leather.)
    if (part?.buildGlass != null)
      clearRow(ctx, CharacterDesign.bottomClear, framing: Framing.legs),
    // (The socks picked are the shins there: what these bottoms paint on
    // them is gone with the leg.)
    if (_socksOverOwn(d) case final over?)
      NoteRow(
        '${over.label} cover the socks these bottoms have, and their '
        'colours: pick "As the bottom wears them" on the Socks page to see '
        'them.',
      ),
    ..._partColours(ctx, part, ColorScope.bottom),
    if (part != null && !part.channels.contains(ColorChannel.bottom))
      channelRow(ctx, ColorChannel.bottom, scope: ColorScope.bottom),
    if (hasFinish(part)) finishRow(ctx, 'bottom'),
  ];
}

/// The socks (or greaves) [d] wears over the ones its bottoms paint on the
/// legs, or null.
SockPart? _socksOverOwn(CharacterDesign d) {
  if (!(FacetParts.bottom(d.bottom)?.channels.contains(ColorChannel.sock) ??
      false)) {
    return null;
  }
  final socks = FacetParts.find(PartSlot.socks, d.socks) as SockPart?;
  return socks?.linesFrom?.call(d.toSpec()) == null ? null : socks;
}

List<PageRow> _shoes(TabCtx ctx) {
  final d = ctx.d;
  final opts = [
    for (final s in partsFor(d, PartSlot.shoes))
      Opt(s.label, repair(d.copyWith(shoes: s.id)), d.shoes == s.id),
  ];
  final part = FacetParts.shoes(d.shoes);
  return [
    optRow(ctx, 'Shoes', opts, framing: Framing.feet),
    ..._partColours(ctx, part, ColorScope.shoes),
    if (part != null && part.channels.isEmpty) ...[
      channelRow(ctx, ColorChannel.shoe, scope: ColorScope.shoes),
      channelRow(ctx, ColorChannel.sole, scope: ColorScope.shoes),
    ],
    if (hasFinish(part)) finishRow(ctx, 'shoes'),
  ];
}

List<PageRow> _socks(TabCtx ctx) {
  final d = ctx.d;
  final opts = [
    for (final s in partsFor(d, PartSlot.socks))
      Opt(s.label, d.copyWith(socks: s.id), d.socks == s.id),
  ];
  return [
    optRow(ctx, 'Socks', opts, framing: Framing.feet),
    if (!socksShow(d.toSpec()))
      NoteRow(
        'The legs of these bottoms cover the socks: pick shorts, a skirt or '
        'something slim to see them.',
      ),
    // (Socks "as the bottom wears them" are painted with the bottom, and
    // have no colour to change where it covers them.)
    if ((FacetParts.find(PartSlot.socks, d.socks) as SockPart?)?.paint !=
            null ||
        (FacetParts.bottom(d.bottom)?.channels.contains(ColorChannel.sock) ??
            false))
      channelRow(
        ctx,
        ColorChannel.sock,
        label: 'Colour',
        allowNone: true,
        scope:
            (FacetParts.find(PartSlot.socks, d.socks) as SockPart?)?.paint ==
                null
            ? ColorScope.bottom
            : ColorScope.socks,
      ),
  ];
}

// ------------------------------------------------------------ outfits

/// The looks worked out last for each list, and for whom: checking them
/// all takes too long to do at every redraw and press.
final _outfitOpts =
    <List<Outfit>, (CharacterDesign, List<Opt<CharacterDesign>>)>{};

PageRow _outfitRow(TabCtx ctx, String label, List<Outfit> list) {
  var known = _outfitOpts[list];
  if (known == null || !identical(known.$1, ctx.d)) {
    known = _outfitOpts[list] = (ctx.d, _outfitsFor(ctx.d, list));
  }
  return optRow(
    ctx,
    label,
    known.$2,
    tile: 1.1,
    none: 'Your own',
    help: 'A whole outfit in one go: top, bottoms, shoes and colours.',
  );
}

/// The looks of [list] that [d] can wear.
List<Opt<CharacterDesign>> _outfitsFor(CharacterDesign d, List<Outfit> list) {
  bool wears(Outfit o) =>
      d.top == o.top &&
      d.bottom == o.bottom &&
      d.shoes == o.shoes &&
      d.print == o.print &&
      d.outer == o.outer &&
      o.accessories.entries.every((e) => d.accessories[e.key] == e.value) &&
      o.colors.entries.every((e) => d.colors[e.key] == e.value);
  // (Of two looks that differ by a hat, the one with the hat is worn:
  // the most that matches wins.)
  var most = -1;
  for (final o in list) {
    if (wears(o)) {
      final n = o.accessories.length + o.colors.length;
      if (n > most) most = n;
    }
  }
  final opts = <Opt<CharacterDesign>>[];
  for (final o in list) {
    final r = o.on(d).copyWith(necklaces: d.necklaces);
    if (r.validate().isNotEmpty) continue;
    opts.add(
      Opt(
        o.label,
        r,
        wears(o) && o.accessories.length + o.colors.length == most,
      ),
    );
  }
  return opts;
}

List<PageRow> _outfits(TabCtx ctx) => [
  _outfitRow(ctx, 'Look', wardrobeOutfits),
];

List<PageRow> _streetJp(TabCtx ctx) => [
  _outfitRow(ctx, 'Street JP', streetJpOutfits),
];

List<PageRow> _wizards(TabCtx ctx) => [
  _outfitRow(ctx, 'Wizards', wizardOutfits),
];

// ------------------------------------------------------------ pictures

/// A big print's own picture on cloth of the colour [ground] ([tiles]
/// across for an all-over tile).
class PrintPicture extends StatefulWidget {
  const PrintPicture({
    super.key,
    required this.id,
    required this.ground,
    this.tiles = 1,
  });
  final String id;
  final int ground;
  final int tiles;

  @override
  State<PrintPicture> createState() => _PrintPictureState();
}

final _printImages = <String, Future<ui.Image>>{};

Future<ui.Image> _printImage(String id, int ground, int tiles) {
  final key = '$id $ground $tiles';
  return _printImages[key] ??= () {
    final a = printArt(id)!;
    final w = a.w * tiles, h = a.h * tiles;
    final px = Uint32List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = a.ps1[(y % a.h) * a.w + (x % a.w)];
        px[y * w + x] = i == 255 ? ground : a.colorOn(i, ground);
      }
    }
    return imageFromArgb(px, w, h);
  }();
}

class _PrintPictureState extends State<PrintPicture> {
  ui.Image? _img;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PrintPicture old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id || old.ground != widget.ground) _load();
  }

  void _load() => _printImage(widget.id, widget.ground, widget.tiles).then((i) {
    if (mounted) setState(() => _img = i);
  });

  @override
  Widget build(BuildContext context) => Container(
    color: Color(widget.ground),
    padding: const EdgeInsets.all(4),
    child: _img == null
        ? null
        : RawImage(
            image: _img,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.none,
          ),
  );
}
