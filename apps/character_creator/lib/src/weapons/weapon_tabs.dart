import 'package:character_kit/facet.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog.dart' show clothPalette;
import '../rows.dart';
import 'weapon_controller.dart';
import 'weapon_render.dart';

/// What a weapon page needs: the weapon, how to change it, the look its
/// pictures are drawn in and what draws them.
class WeaponCtx {
  WeaponCtx(this.controller, this.look, this.thumbs);
  final WeaponController controller;
  final FacetLook look;
  final WeaponThumbs thumbs;

  WeaponDesign get d => controller.design;
  void set(WeaponDesign next) => controller.set(next);
}

/// What a page's shuffle changes.
enum WeaponShuffle {
  /// The design and its colourway (the menu's "Randomise everything").
  all,

  /// The part in the page's slot.
  part,

  /// The sizes of the part in the page's slot.
  sizes,

  /// The colours of the part in the page's slot.
  materials,

  /// The colourway.
  colours,
}

/// One page of a weapon category: its name, the camera shot it wants
/// ([WeaponCam.shots]), its rows, what its shuffle changes and the slot
/// it is about (null: the whole weapon).
class WeaponPage {
  const WeaponPage(
    this.label,
    this.shot,
    this.rows, {
    this.shuffle = WeaponShuffle.colours,
    this.slot,
  });
  final String label, shot;
  final List<PageRow> Function(WeaponCtx ctx) rows;
  final WeaponShuffle shuffle;
  final WeaponSlot? slot;
}

/// A category of the top bar in the Weapon Creator, with its pages.
class WeaponCategory {
  const WeaponCategory(this.id, this.label, this.icon, this.pages);
  final String id, label;
  final IconData icon;
  final List<WeaponPage> pages;
}

/// The categories for a sword or a shield, as the Character Creator's
/// are laid out: a category a part (Blade, Guard, Grip, Pommel; or Shape,
/// Face, Rim, Boss, Extras), each with its pages (Style: which part;
/// Adjust: its sizes; Colour: each of its zones' material and colour).
/// The colourway (the whole weapon's colours at once) is the first row
/// of the first part's Colour page. Ready-made and saved weapons are in
/// the menu (Load).
List<WeaponCategory> weaponCategoriesFor(WeaponKind kind) => switch (kind) {
  WeaponKind.sword => _swordCategories,
  WeaponKind.shield => _shieldCategories,
  WeaponKind.vape => _vapeCategories,
  WeaponKind.brush => _brushCategories,
  WeaponKind.stick => _stickCategories,
  WeaponKind.gun => _gunCategories,
};

final _swordCategories = <WeaponCategory>[
  _typeCategory,
  for (final s in weaponSlotsOf(WeaponKind.sword)) _slotCategory(s),
];
final _shieldCategories = <WeaponCategory>[
  _typeCategory,
  for (final s in weaponSlotsOf(WeaponKind.shield)) _slotCategory(s),
];
final _vapeCategories = <WeaponCategory>[
  _typeCategory,
  for (final s in weaponSlotsOf(WeaponKind.vape)) _slotCategory(s),
];
final _brushCategories = <WeaponCategory>[
  _typeCategory,
  for (final s in weaponSlotsOf(WeaponKind.brush)) _slotCategory(s),
];

final _stickCategories = <WeaponCategory>[
  _typeCategory,
  for (final s in weaponSlotsOf(WeaponKind.stick)) _slotCategory(s),
];

final _gunCategories = <WeaponCategory>[
  _typeCategory,
  for (final s in weaponSlotsOf(WeaponKind.gun)) _slotCategory(s),
];

/// The kinds of weapon the TYPE tab offers, in order: a new kind of
/// weapon is a new entry here (and its types and parts).
const weaponKindNames = <(WeaponKind, String)>[
  (WeaponKind.sword, 'Blades'),
  (WeaponKind.shield, 'Shields'),
  (WeaponKind.vape, 'Wands'),
  (WeaponKind.brush, 'Brushes'),
  (WeaponKind.stick, 'Walking sticks'),
  (WeaponKind.gun, 'Guns'),
];

/// The first tab for every kind: which kind of weapon this is. Picking
/// one starts from its first ready-made design (as Load does) and its
/// own part tabs follow; the current kind stays as it is.
final _typeCategory = WeaponCategory('type', 'Type', Icons.category_outlined, [
  WeaponPage('Type', 'full', (ctx) {
    final now = ctx.controller.type.kind;
    return [
      _row(
        ctx,
        'Weapon type',
        [
          for (final (k, name) in weaponKindNames)
            (
              name,
              k == now ? ctx.d : readyWeapons(ctx.d, k).first.$2,
              k == now,
            ),
        ],
        id: 'weaponKind',
        help: 'Blades, shields or wands. Ready-made ones are in Load.',
      ),
    ];
  }),
]);

const _icons = <WeaponSlot, IconData>{
  WeaponSlot.blade: Icons.colorize,
  WeaponSlot.guard: Icons.horizontal_rule,
  WeaponSlot.grip: Icons.back_hand_outlined,
  WeaponSlot.pommel: Icons.circle_outlined,
  WeaponSlot.shape: Icons.shield_outlined,
  WeaponSlot.face: Icons.brush_outlined,
  WeaponSlot.rim: Icons.radio_button_unchecked,
  WeaponSlot.boss: Icons.adjust,
  WeaponSlot.extras: Icons.extension_outlined,
  WeaponSlot.body: Icons.battery_full,
  WeaponSlot.cart: Icons.science_outlined,
  WeaponSlot.tip: Icons.air,
  WeaponSlot.buttons: Icons.gamepad_outlined,
  WeaponSlot.port: Icons.power_outlined,
  WeaponSlot.screen: Icons.monitor,
  WeaponSlot.trim: Icons.auto_awesome,
  WeaponSlot.bristles: Icons.brush,
  WeaponSlot.paint: Icons.format_color_fill,
  WeaponSlot.ferrule: Icons.view_stream_outlined,
  WeaponSlot.handle: Icons.straighten,
  WeaponSlot.handleEnd: Icons.arrow_downward,
  WeaponSlot.brushFace: Icons.sentiment_satisfied_outlined,
  WeaponSlot.charm: Icons.auto_awesome_outlined,
  WeaponSlot.stickHandle: Icons.back_hand_outlined,
  WeaponSlot.shaft: Icons.straighten,
  WeaponSlot.stickTip: Icons.arrow_downward,
  WeaponSlot.stickCharm: Icons.auto_awesome_outlined,
  WeaponSlot.gunBody: Icons.widgets_outlined,
  WeaponSlot.barrel: Icons.straighten,
  WeaponSlot.gunGrip: Icons.back_hand_outlined,
  WeaponSlot.magazine: Icons.inventory_2_outlined,
  WeaponSlot.stock: Icons.view_stream_outlined,
  WeaponSlot.sights: Icons.gps_fixed,
  WeaponSlot.gunExtra: Icons.auto_awesome_outlined,
};

/// Whether option [o] is about colour (what a part is made of, or a
/// face's colours swapped round), so it goes on the Colour page.
bool isColourOption(WeaponOption o) => o.material || o.id == 'swap';

/// Whether option [o] is a size (a number), for the Adjust page.
bool isSizeOption(WeaponOption o) => !o.isChoice;

/// Whether option [o] is a choice of style, beside the parts.
bool _isStyleOption(WeaponOption o) => o.isChoice && !isColourOption(o);

/// A part's category: Style, and Adjust and Colour when any of the
/// slot's parts has such options.
WeaponCategory _slotCategory(WeaponSlot slot) {
  final shot = slot.kind == WeaponKind.shield && slot != WeaponSlot.shape
      ? 'face'
      : 'full';
  final options = [for (final p in weaponPartsOf(slot)) ...p.options];
  return WeaponCategory(slot.name, slot.label, _icons[slot]!, [
    WeaponPage(
      'Style',
      shot,
      (ctx) => _styleRows(ctx, slot),
      shuffle: WeaponShuffle.part,
      slot: slot,
    ),
    if (options.any(isSizeOption))
      WeaponPage(
        'Adjust',
        shot,
        (ctx) => [
          ..._optionRows(ctx, slot, isSizeOption, 'adjust'),
          ?_whyNot(ctx.d, slot),
        ],
        shuffle: WeaponShuffle.sizes,
        slot: slot,
      ),
    WeaponPage(
      'Colour',
      shot,
      (ctx) => _colourRows(ctx, slot),
      shuffle: WeaponShuffle.materials,
      slot: slot,
    ),
  ]);
}

/// A row choosing one of [options] (each a design), pictured.
ChoiceRow _row(
  WeaponCtx ctx,
  String label,
  List<(String, WeaponDesign, bool)> options, {
  required String id,
  String? help,
  String none = '—',
  List<int?>? swatches,
}) => ChoiceRow(
  label,
  [
    for (final (i, (name, d, on)) in options.indexed)
      Choice(
        name,
        selected: on,
        swatch: swatches?[i],
        pick: () => ctx.set(d),
        preview: () => ctx.controller.startPreview(d),
        picture: () =>
            WeaponThumb(thumbs: ctx.thumbs, design: d, look: ctx.look),
      ),
  ],
  id: id,
  help: help,
  none: none,
  endPreview: ctx.controller.endPreview,
);

/// Every ready-made design of [kind], as [d] would load it: in its own
/// colourway (the current one when it has it), with [d]'s name. True:
/// the one [d] is (as made).
List<(String, WeaponDesign, bool)> readyWeapons(
  WeaponDesign d,
  WeaponKind kind,
) => [
  for (final t in weaponTypesOf(kind))
    (
      t.label,
      d.copyWith(
        type: t.id,
        colourway: t.colourway(d.colourway).id,
        name: '',
        parts: const {},
        options: const {},
      ),
      d.type == t.id && !d.custom,
    ),
];

/// Where a weapon is carried, for the Load screen.
const weaponCarryNote =
    'Swords, guns and vape wands go in the right hand, shields on the left '
    'arm. '
    'Save one and '
    'the Character Creator can carry it (Gear).';

/// A part's Style page: every part for [slot] (a picture of the weapon
/// with each), then the chosen part's choices of style.
List<PageRow> _styleRows(WeaponCtx ctx, WeaponSlot slot) {
  final d = ctx.d;
  final parts = weaponPartsOf(slot);
  final extras = slot == WeaponSlot.extras;
  return [
    if (extras)
      ChoiceRow(
        'Extras',
        [
          for (final p in parts)
            () {
              final on = d.extras.contains(p);
              final shown = on ? d : d.withPart(p);
              return Choice(
                p.label,
                selected: on,
                pick: () => ctx.set(ctx.d.withPart(p)),
                preview: () => ctx.controller.startPreview(shown),
                picture: () => WeaponThumb(
                  thumbs: ctx.thumbs,
                  design: shown,
                  look: ctx.look,
                ),
              );
            }(),
        ],
        kind: ChoiceKind.many,
        id: 'extras',
        none: 'None',
        help: 'Switch extras on and off; any number go together.',
        endPreview: ctx.controller.endPreview,
      )
    else if (vapeOptionShows(d, slot))
      _row(
        ctx,
        slot.label,
        [for (final p in parts) (p.label, d.withPart(p), d.partAt(slot) == p)],
        id: slot.name,
        help: _help[slot],
      ),
    ..._optionRows(ctx, slot, _isStyleOption, 'style', note: false),
    ?_whyNot(d, slot),
  ];
}

/// Why [slot]'s part cannot be changed on [d]'s body (null: it can).
NoteRow? _whyNot(WeaponDesign d, WeaponSlot slot) => vapeOptionShows(d, slot)
    ? null
    : NoteRow(
        slot == WeaponSlot.cart
            ? 'An all-in-one holds its own oil, so no cartridge hangs on it: '
                  'its glass, its fill and the mouthpiece\'s width are its '
                  'own. Its slots go with the export for a game.'
            : 'The cup\'s straw is its mouthpiece: it takes a length, a '
                  'width and a material.',
      );

/// The options of the part(s) in [slot] that [which] picks, and a way
/// back to how they were made once any is changed ([page]: the page's
/// name, for the row's id). Nothing to show: a note ([note]).
List<PageRow> _optionRows(
  WeaponCtx ctx,
  WeaponSlot slot,
  bool Function(WeaponOption) which,
  String page, {
  bool note = true,
}) {
  final d = ctx.d;
  final extras = slot == WeaponSlot.extras;
  final colours = ctx.controller.type.colourway(d.colourway);
  final rows = <PageRow>[];
  final keys = <String>{};
  for (final part in extras ? d.extras : [?d.partAt(slot)]) {
    for (final o in part.options) {
      if (!which(o) || !vapeOptionShows(d, slot, o.id)) continue;
      final key = '${slot.name}.${o.id}';
      keys.add(key);
      final v = d.option(slot, o);
      if (o.isChoice) {
        final labels = o.labels;
        rows.add(
          ChoiceRow(
            o.label,
            [
              for (var i = 0; i < labels.length; i++)
                () {
                  final next = d.withOption(slot, o, i.toDouble());
                  return Choice(
                    labels[i],
                    selected: v.round() == i,
                    swatch: o.material ? o.swatch(colours, i) : null,
                    pick: () => ctx.set(next),
                    preview: () => ctx.controller.startPreview(next),
                    picture: o.material
                        ? null
                        : () => WeaponThumb(
                            thumbs: ctx.thumbs,
                            design: next,
                            look: ctx.look,
                          ),
                  );
                }(),
            ],
            id: key,
            endPreview: ctx.controller.endPreview,
          ),
        );
      } else {
        rows.add(
          NumberRow(
            o.label,
            value: v,
            min: o.min,
            max: o.max,
            steps: o.steps,
            rest: o.value,
            format: o.format,
            onChanged: (x) => ctx.set(ctx.d.withOption(slot, o, x)),
            id: key,
          ),
        );
      }
    }
  }
  if (rows.isEmpty) {
    if (note) {
      rows.add(
        NoteRow(
          extras
              ? 'No extras on: switch some on in Style.'
              : 'Nothing to change here for this ${slot.label.toLowerCase()}.',
        ),
      );
    }
    return rows;
  }
  if (d.options.keys.any(keys.contains)) {
    rows.add(
      ActionRow(
        'Back to how it was made',
        icon: Icons.restart_alt,
        id: 'reset:${slot.name}:$page',
        run: (_) => ctx.set(
          ctx.d.copyWith(
            options: {
              for (final e in ctx.d.options.entries)
                if (!keys.contains(e.key)) e.key: e.value,
            },
          ),
        ),
      ),
    );
  }
  return rows;
}

/// What each zone of a part is called, where its colourway colour has a
/// name of its own there.
const _zoneNames = <WeaponSlot, Map<WeaponChannel, String>>{
  WeaponSlot.blade: {
    WeaponChannel.main: 'Edge',
    WeaponChannel.second: 'Core',
    WeaponChannel.metal: 'Fittings',
  },
  WeaponSlot.shape: {
    WeaponChannel.main: 'Body',
    WeaponChannel.second: 'Second body',
  },
  WeaponSlot.face: {
    WeaponChannel.main: 'Field',
    WeaponChannel.second: 'Second field',
  },
  WeaponSlot.rim: {WeaponChannel.gem: 'Studs'},
  WeaponSlot.body: {
    WeaponChannel.main: 'Body',
    WeaponChannel.second: 'Battery wrap',
    WeaponChannel.metal: 'Fittings',
    WeaponChannel.gem: 'Glow',
  },
  WeaponSlot.cart: {WeaponChannel.gem: 'Liquid'},
  WeaponSlot.trim: {WeaponChannel.gem: 'Glow'},
};

const _channelNames = <WeaponChannel, String>{
  WeaponChannel.main: 'Main',
  WeaponChannel.second: 'Second',
  WeaponChannel.metal: 'Metal',
  WeaponChannel.wrap: 'Wrap',
  WeaponChannel.gem: 'Jewel',
};

/// The palette a zone's colour is picked from.
final _palette = [
  ...clothPalette,
  ('Steel', 0xFFC9D2DC),
  ('Gold', 0xFFE8B730),
  ('Bronze', 0xFFB8743A),
  ('Bone', 0xFFEFE6CC),
];

/// A part's Colour page: for each zone it is drawn in (a blade's edge and
/// core, a guard's metal and jewel...), what it is made of and its own
/// colour; then any other colour choice of the part (a face's colours
/// swapped). The first part's page starts with the colourway, the whole
/// weapon's colours at once.
List<PageRow> _colourRows(WeaponCtx ctx, WeaponSlot slot) {
  final d = ctx.d;
  final colours = ctx.controller.type.colourway(d.colourway);
  final rows = <PageRow>[];
  if (slot == weaponSlotsOf(ctx.controller.type.kind).first) {
    rows.addAll(_colourway(ctx));
  }
  final zones = [
    for (final z in weaponZones(d))
      if (z.slot == slot) z,
  ];
  String? extra;
  final used = <WeaponOption>{};
  for (final z in zones) {
    final part = z.extra == null
        ? d.partAt(slot)
        : d.extras.where((e) => e.id == z.extra).firstOrNull;
    if (part == null) continue;
    if (!vapeOptionShows(d, slot, 'material') &&
        weaponMaterialOptions(part).any((m) => m.$1 == z.channel)) {
      continue;
    }
    if (z.extra != null && z.extra != extra) {
      extra = z.extra;
      rows.add(HeadingRow(part.label));
    }
    final cover = [
      for (final (c, o) in weaponMaterialOptions(part))
        if (c == z.channel) o,
    ].firstOrNull;
    // (Its name: the part's own option's, else the zone's.)
    var name =
        _zoneNames[slot]?[z.channel] ??
        (cover == null
            ? _channelNames[z.channel]!
            : cover.id == 'material'
            ? ''
            : cover.label.replaceAll(RegExp(r' ?material$'), ''));
    if (name.isNotEmpty && name == part.label) name = '';
    final own = d.zoneColour(z);
    // What it shows when it has no colour of its own.
    final int shows;
    if (cover != null) {
      used.add(cover);
      final v = d.option(slot, cover).round();
      shows = cover.swatch(colours, v) ?? _channel(colours, z.channel);
      rows.add(
        _materialRow(
          ctx,
          name.isEmpty ? 'Material' : '$name material',
          cover.labels,
          v,
          (i) => d.withZoneColour(z, null).withOption(slot, cover, i * 1.0),
          (i) => cover.swatch(colours, i),
          id: '${slot.name}.${cover.id}',
          over: own != null,
        ),
      );
    } else {
      final v = d.zoneMaterial(z);
      shows =
          weaponZoneMaterial.swatch(colours, v) ?? _channel(colours, z.channel);
      rows.add(
        _materialRow(
          ctx,
          name.isEmpty ? 'Material' : '$name material',
          weaponZoneMaterial.labels,
          v,
          (i) => d.withZoneMaterial(z, i),
          (i) => weaponZoneMaterial.swatch(colours, i),
          id: z.materialKey,
          over: own != null,
        ),
      );
    }
    WeaponDesign coloured(int? c) {
      var next = ctx.d;
      // (A colour of its own: its material goes back to as made, so what
      // was picked last is what shows.)
      if (c != null && cover != null) next = next.withOption(slot, cover, 0);
      return next.withZoneColour(z, c);
    }

    rows.add(
      ColourRow(
        name.isEmpty ? 'Colour' : '$name colour',
        id: z.colourKey,
        value: own,
        palette: _palette,
        allowNone: true,
        noneLabel: 'Its material\'s',
        noneShows: shows,
        onPick: (c) => ctx.set(coloured(c)),
        onPreview: (c) => ctx.controller.startPreview(coloured(c)),
        endPreview: ctx.controller.endPreview,
      ),
    );
  }
  // Colour choices of the part's that are not a zone's (a face's colours
  // swapped round).
  rows.addAll(
    _optionRows(
      ctx,
      slot,
      (o) => isColourOption(o) && !used.contains(o),
      'colour',
      note: false,
    ),
  );
  final keys = {
    for (final z in zones) ...[z.materialKey, z.colourKey],
    for (final o in used) '${slot.name}.${o.id}',
  };
  if (d.options.keys.any(keys.contains)) {
    rows.add(
      ActionRow(
        'Back to how it was made',
        icon: Icons.restart_alt,
        id: 'reset:${slot.name}:zones',
        run: (_) => ctx.set(
          ctx.d.copyWith(
            options: {
              for (final e in ctx.d.options.entries)
                if (!keys.contains(e.key)) e.key: e.value,
            },
          ),
        ),
      ),
    );
  }
  if (rows.isEmpty) {
    rows.add(
      NoteRow(
        slot == WeaponSlot.extras
            ? 'No extras on: switch some on in Style.'
            : 'Nothing to colour here for this ${slot.label.toLowerCase()}.',
      ),
    );
  }
  return rows;
}

int _channel(WeaponColors c, WeaponChannel ch) => switch (ch) {
  WeaponChannel.main => c.main,
  WeaponChannel.second => c.second,
  WeaponChannel.metal => c.metal,
  WeaponChannel.wrap => c.wrap,
  WeaponChannel.gem => c.gem,
};

/// A zone's material row: its choices by name with their colours
/// ([over]: a colour of its own is on, which a pick here replaces).
ChoiceRow _materialRow(
  WeaponCtx ctx,
  String label,
  List<String> labels,
  int at,
  WeaponDesign Function(int i) result,
  int? Function(int i) swatch, {
  required String id,
  bool over = false,
}) => ChoiceRow(
  label,
  [
    for (var i = 0; i < labels.length; i++)
      () {
        final next = result(i);
        return Choice(
          labels[i],
          selected: !over && at == i,
          swatch: swatch(i),
          pick: () => ctx.set(next),
          preview: () => ctx.controller.startPreview(next),
        );
      }(),
  ],
  id: id,
  none: 'Own colour',
  endPreview: ctx.controller.endPreview,
);

const _help = <WeaponSlot, String>{
  WeaponSlot.blade:
      'Any blade fits any guard, grip and pommel. Its length, width and '
      'curve are in Adjust.',
  WeaponSlot.guard: 'The guard sits where the blade meets the grip.',
  WeaponSlot.grip: 'Longer grips take two hands.',
  WeaponSlot.pommel: 'The pommel caps the end of the grip.',
  WeaponSlot.shape: 'Tall shapes hang point down on the arm.',
  WeaponSlot.face: 'What is painted on the face, in the colourway.',
  WeaponSlot.rim: 'The rim round the edge, and its studs.',
  WeaponSlot.boss: 'The boss in the middle of the face.',
  WeaponSlot.body:
      'The battery the wand is held by. Its finish and size '
      'are in Style and Adjust; a see-through material shows its insides.',
  WeaponSlot.gunBody:
      'The middle of the gun: every barrel, grip, magazine and stock fits it.',
  WeaponSlot.barrel:
      'A flared barrel, or one with a pump, is held with the other hand too.',
  WeaponSlot.magazine:
      'Where the shots are kept. A revolver keeps them in its cylinder.',
  WeaponSlot.stock: 'What rests on the shoulder.',
  WeaponSlot.sights: 'What it is aimed with, on top of the body.',
  WeaponSlot.cart:
      'The glass cartridges: their count (Adjust) is the '
      'wand\'s slots.',
};

/// The colourway: the whole weapon's colours at once.
List<PageRow> _colourway(WeaponCtx ctx) {
  final d = ctx.d, t = ctx.controller.type;
  return [
    _row(
      ctx,
      'Colourway (all parts)',
      [
        for (final c in t.colourways)
          (c.label, d.copyWith(colourway: c.id), d.colourway == c.id),
      ],
      swatches: [for (final c in t.colourways) c.main],
      id: 'colourway',
    ),
  ];
}
