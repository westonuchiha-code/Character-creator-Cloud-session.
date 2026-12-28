import 'package:character_kit/facet.dart' show FacetLook;
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../rows.dart';
import '../text_entry.dart';
import '../widgets.dart' show padUi;
import 'book_reader.dart';
import 'item_controller.dart';
import 'item_render.dart';

part 'family_tabs.dart';

/// What an item page needs: the item, how to change it, the look its
/// pictures are drawn in, what draws them, and the preview's shake.
class ItemCtx {
  ItemCtx(this.controller, this.look, this.thumbs, {this.shake});
  final ItemController controller;
  final FacetLook look;
  final ItemThumbs thumbs;
  final VoidCallback? shake;

  GameItemDesign get d => controller.design;
  void set(GameItemDesign next, {String? group}) =>
      controller.set(next, group: group);
}

/// One page of a category: its name, the shot the camera goes to, its
/// rows.
class ItemPage {
  const ItemPage(this.label, this.shot, this.rows);
  final String label, shot;
  final List<PageRow> Function(ItemCtx ctx) rows;
}

/// A category of the top bar, with its pages. [area]: what "shuffle"
/// changes here (null: everything).
class ItemCategory {
  const ItemCategory(this.id, this.label, this.icon, this.pages, {this.area});
  final String id, label;
  final IconData icon;
  final List<ItemPage> pages;
  final String? area;
}

/// The categories for an item of [family] (potions: [itemCategories]).
List<ItemCategory> itemCategoriesFor(String family) => switch (family) {
  'key' => keyCategories,
  'coin' => coinCategories,
  'gem' => gemCategories,
  'book' => bookCategories,
  'box' => boxCategories,
  'spikeball' => spikeballCategories,
  'orb' => orbCategories,
  'mushroom' => mushroomCategories,
  'desk' => deskCategories,
  'chest' => chestCategories,
  _ when isPlainFamily(family) => plainCategories(family),
  _ => itemCategories,
};

/// The Item Creator's categories, type first: the family and the
/// container, then its shape, cap, liquid, floaties, label and extras.
final List<ItemCategory> itemCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'container'),
  ItemCategory('shape', 'Shape', Icons.height, [
    ItemPage(
      'Size',
      'item',
      (c) => _sliders(c, const [
        'height',
        'width',
        'size',
      ], 'This container keeps its size.'),
    ),
    ItemPage(
      'Neck',
      'item',
      (c) => _sliders(c, const [
        'neckLen',
        'neckWidth',
        'shoulder',
      ], 'This container has no neck or shoulder to shape.'),
    ),
    ItemPage(
      'Material',
      'item',
      (c) => [
        ?_slot(c, 'material', 'item'),
        ?_slot(c, 'emboss', 'label'),
        ..._colours(c, const ['body']),
      ],
    ),
  ], area: 'shape'),
  ItemCategory('cap', 'Cap', Icons.vertical_align_top, [
    ItemPage(
      'Cap',
      'cap',
      (c) => [
        ?_slot(c, 'cap', 'cap'),
        ..._colours(c, const ['cap', 'cap2']),
      ],
    ),
  ], area: 'cap'),
  ItemCategory('liquid', 'Liquid', Icons.water_drop_outlined, [
    ItemPage(
      'Liquid',
      'item',
      (c) => [
        ?_slot(c, 'clarity', 'item'),
        ..._colours(c, const ['liquid']),
        ?_slider(c, 'fill'),
        ?_slot(c, 'glow', 'item'),
        ..._inside(c),
      ],
    ),
    ItemPage(
      'Magic',
      'item',
      (c) => [
        ..._optional(c, 'smoke', 'item', 'Smoke swirls in standing bottles.'),
        ..._colours(c, const ['smoke']),
        ..._optional(c, 'fizz', 'item', null),
        ..._inside(c, room: true),
        NoteRow('Smoke needs some width: a very slim bottle shows none.'),
      ],
    ),
  ], area: 'liquid'),
  ItemCategory('floaties', 'Floaties', Icons.bubble_chart_outlined, [
    ItemPage(
      'Floaties',
      'item',
      (c) => [
        ..._optional(c, 'floaties', 'item', 'Floaties need a standing bottle.'),
        ?_slider(c, 'count'),
        ..._colours(c, const ['floaty']),
        ..._inside(c, room: true),
        NoteRow(
          'Orbitz hang and drift, never settle. Boba sink and bounce '
          'when shaken.',
        ),
        if (c.shake != null)
          ActionRow('Shake it', icon: Icons.vibration, run: (_) => c.shake!()),
      ],
    ),
  ], area: 'floaties'),
  ItemCategory('label', 'Label', Icons.label_outline, [
    ItemPage(
      'Label',
      'label',
      (c) => [
        ?_slot(c, 'label', 'label'),
        ..._optional(c, 'neckLabel', 'item', null),
        ?_slot(c, 'brand', 'label'),
        ?_slot(c, 'pattern', 'label'),
      ],
    ),
    const ItemPage('Colours', 'label', _colourway),
    ItemPage('Chill', 'item', (c) => [?_slot(c, 'chill', 'item')]),
  ], area: 'label'),
  ItemCategory('extra', 'Extra', Icons.inventory_2_outlined, [
    ItemPage(
      'Extra',
      'full',
      (c) => [
        ?_slot(c, 'carrier', 'full'),
        if (!carrierFits(c.d))
          NoteRow('A 12-pack carton holds small round bottles and cans.'),
      ],
    ),
  ], area: 'extra'),
];

// ------------------------------------------------------------ helpers

List<PageRow> _typeRows(ItemCtx c) {
  final fam = familyOf(c.d.family);
  final later = [
    for (final f in itemFamilies)
      if (!f.ready) f.label,
  ];
  final main = ItemKit.slot(fam.main)!;
  final follow = followMain[fam.id] ?? const <String>[];
  final on = main.valueIn(c.d);
  return [
    _row(
      c,
      'Family',
      [
        for (final f in itemFamilies)
          if (f.ready)
            (
              f.label,
              f.id == c.d.family ? c.d : ItemKit.startOf(f.id),
              f.id == c.d.family,
            ),
      ],
      shot: 'item',
      id: 'family',
    ),
    NoteRow('Coming later: ${later.join(', ')}.'),
    _row(
      c,
      main.label,
      [
        for (final o in main.options)
          (
            o.label,
            ItemKit.repair(
              c.d.copyWith(
                parts: {
                  for (final e in c.d.parts.entries)
                    if (!follow.contains(e.key)) e.key: e.value,
                  main.id: o.id,
                },
              ),
            ),
            o.id == on,
          ),
      ],
      shot: 'item',
      id: 'part:${main.id}',
      tips: [
        for (final o in main.options)
          o.note.isEmpty ? o.label : '${o.label} – ${o.note}',
      ],
    ),
  ];
}

/// A row choosing from [results]: left and right step through them, A
/// opens a grid of pictures of the item with each one ([shot]).
ChoiceRow _row(
  ItemCtx ctx,
  String label,
  List<(String, GameItemDesign, bool)> results, {
  required String shot,
  String? id,
  List<String?>? tips,
}) => ChoiceRow(
  label,
  [
    for (final (i, (name, result, on)) in results.indexed)
      Choice(
        name,
        selected: on,
        tip: tips?[i],
        pick: () => ctx.set(result),
        preview: () => ctx.controller.startPreview(result),
        picture: () => ItemThumb(
          thumbs: ctx.thumbs,
          design: result,
          shot: shot,
          look: ctx.look,
        ),
      ),
  ],
  id: id,
  endPreview: ctx.controller.endPreview,
);

ChoiceRow? _slot(ItemCtx ctx, String id, String shot) {
  final slot = ItemKit.slot(id);
  if (slot == null) return null;
  final on = slot.valueIn(ctx.d);
  final options = slot.optionsFor(ctx.d);
  return _row(
    ctx,
    slot.label,
    [for (final o in options) (o.label, slot.setIn(ctx.d, o.id), o.id == on)],
    tips: [
      for (final o in options)
        o.note.isEmpty ? o.label : '${o.label} – ${o.note}',
    ],
    shot: shot,
    id: 'part:$id',
  );
}

/// Why nothing in the container is seen ([room]: or has none to be in).
List<PageRow> _inside(ItemCtx ctx, {bool room = false}) => [
  if (!liquidShows(ctx.d))
    NoteRow(
      'This container is not see-through: what is in it goes with the '
      'export for a game, but is not seen.',
    )
  else if (room && flatContainer(ctx.d))
    NoteRow(
      'This one is flat: smoke, bubbles and floaties have no room in it. '
      'They go with the export for a game.',
    ),
];

/// A slot that only matters for some items: its row, or a note why not.
List<PageRow> _optional(ItemCtx ctx, String id, String shot, String? why) {
  final slot = ItemKit.slot(id)!;
  if (slot.when?.call(ctx.d) ?? true) return [?_slot(ctx, id, shot)];
  return [if (why != null) NoteRow(why)];
}

NumberRow? _slider(ItemCtx ctx, String id) {
  final s = ItemKit.slider(id)!;
  if (!ItemKit.sliderApplies(ctx.d, id)) return null;
  final count = s.whole;
  return NumberRow(
    s.label,
    id: 'slider:$id',
    value: s.valueIn(ctx.d),
    min: s.min,
    max: s.max,
    rest: s.rest,
    steps: count ? (s.max - s.min).round() : 20,
    format: count
        ? (v) => '${v.round()}'
        : id == 'fill'
        ? (v) => '${(v * 100).round()}%'
        : null,
    onChanged: (v) => ctx.set(
      ctx.d.withSlider(id, count ? v.roundToDouble() : v),
      group: 'slider $id',
    ),
  );
}

List<PageRow> _sliders(ItemCtx ctx, List<String> ids, String none) {
  final rows = [for (final id in ids) ?_slider(ctx, id)];
  return rows.isEmpty ? [NoteRow(none)] : rows;
}

ColourRow _channel(ItemCtx ctx, ItemChannel ch) {
  GameItemDesign with_(int? c) => c == null ? ctx.d : ctx.d.withColor(ch.id, c);
  return ColourRow(
    ch.label,
    id: 'colour:${ch.id}',
    value: ch.valueIn(ctx.d),
    palette: [for (final c in ch.swatches) ('', c)],
    onPick: (c) {
      if (c != null) ctx.set(with_(c), group: 'colour ${ch.id}');
    },
    onPreview: (c) => ctx.controller.startPreview(with_(c)),
    endPreview: ctx.controller.endPreview,
  );
}

List<PageRow> _colours(ItemCtx ctx, List<String> ids) => [
  for (final id in ids)
    if (ItemKit.channel(id) case final ch?)
      if (ch.when?.call(ctx.d) ?? true) _channel(ctx, ch),
];

List<PageRow> _colourway(ItemCtx ctx) => [
  _row(
    ctx,
    'Colourway',
    [for (final w in itemColorways) (w.label, w.applyTo(ctx.d), w.isOn(ctx.d))],
    shot: 'label',
    id: 'colourway',
  ),
  ..._colours(ctx, const ['labelBg', 'labelInk', 'labelAccent']),
];

/// The ready-made items, repaired, and whether [d] is each.
List<(String, GameItemDesign, bool)> readyItems(GameItemDesign d) => [
  for (final r in gameItemPresets)
    if (ItemKit.repair(r) case final ready) (r.name, ready, sameItem(d, ready)),
];
