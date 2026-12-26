import 'package:character_kit/facet.dart' show FacetLook;
import 'package:material_ui/material_ui.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

import '../rows.dart';
import 'vehicle_controller.dart';
import 'vehicle_render.dart';

/// What a vehicle page needs: the vehicle, how to change it, the look its
/// pictures are drawn in and what draws them.
class VehicleCtx {
  VehicleCtx(this.controller, this.look, this.thumbs);
  final VehicleController controller;
  final FacetLook look;
  final VehicleThumbs thumbs;

  VehicleDesign get d => controller.design;
  void set(VehicleDesign next, {String? group}) =>
      controller.set(next, group: group);
}

/// One page of a category: its name, the shot the camera goes to, its
/// rows.
class VehiclePage {
  const VehiclePage(this.label, this.shot, this.rows);
  final String label, shot;
  final List<PageRow> Function(VehicleCtx ctx) rows;
}

/// A category of the top bar, with its pages. [area]: what "shuffle"
/// changes here (null: everything).
class VehicleCategory {
  const VehicleCategory(
    this.id,
    this.label,
    this.icon,
    this.pages, {
    this.area,
  });
  final String id, label;
  final IconData icon;
  final List<VehiclePage> pages;
  final String? area;
}

/// The Vehicle Creator's categories, type first (as the Weapon
/// Creator's): the chassis, then the body, then what goes on them.
final List<VehicleCategory> vehicleCategories = [
  VehicleCategory('chassis', 'Chassis', Icons.directions_car_outlined, [
    VehiclePage('Chassis', 'full', (c) => [?_slot(c, 'chassis', 'full')]),
    VehiclePage(
      'Wheels',
      'wheels',
      (c) => [
        ..._optional(c, 'rims', 'wheels', 'A boat hull has no wheels.'),
        ..._optional(c, 'tread', 'wheels', null),
        if (c.d.chassis != 'boat') ..._colours(c, const ['rim', 'tyre']),
      ],
    ),
    VehiclePage(
      'Motor',
      'back',
      (c) => [
        ?_slot(c, 'motor', 'back'),
        ..._colours(c, const ['frame']),
      ],
    ),
  ], area: 'chassis'),
  VehicleCategory('body', 'Body', Icons.local_shipping_outlined, [
    VehiclePage(
      'Body',
      'full',
      (c) => [
        ?_slot(c, 'body', 'full'),
        NoteRow('Any body goes on any chassis.'),
      ],
    ),
  ], area: 'body'),
  VehicleCategory('cockpit', 'Cockpit', Icons.event_seat_outlined, [
    VehiclePage(
      'Seats',
      'cockpit',
      (c) => [
        ?_slot(c, 'seats', 'cockpit'),
        ?_slot(c, 'seat', 'cockpit'),
        ..._colours(c, const ['seat']),
      ],
    ),
    VehiclePage(
      'Steering',
      'cockpit',
      (c) => [
        ?_slot(c, 'steer', 'cockpit'),
        ..._optional(c, 'screen', 'front', 'This body has its own glass.'),
      ],
    ),
  ], area: 'cockpit'),
  VehicleCategory('front', 'Front', Icons.wb_iridescent_outlined, [
    VehiclePage(
      'Front',
      'front',
      (c) => [?_slot(c, 'bumperF', 'front'), ?_slot(c, 'headlights', 'front')],
    ),
  ], area: 'front'),
  VehicleCategory('back', 'Back', Icons.flag_outlined, [
    VehiclePage(
      'Back',
      'back',
      (c) => [
        ?_slot(c, 'spoiler', 'back'),
        ?_slot(c, 'exhaust', 'back'),
        ?_slot(c, 'bumperR', 'back'),
        ?_slot(c, 'taillights', 'back'),
      ],
    ),
  ], area: 'back'),
  VehicleCategory('top', 'Top', Icons.roofing_outlined, [
    VehiclePage(
      'Top',
      'full',
      (c) => [
        ..._optional(c, 'rack', 'full', 'A roof rack needs a flat roof.'),
        ?_slot(c, 'antenna', 'full'),
        ..._colours(c, const ['flag']),
      ],
    ),
  ], area: 'top'),
  VehicleCategory('paint', 'Paint', Icons.palette_outlined, [
    const VehiclePage('Colourway', 'full', _colourway),
    VehiclePage(
      'Stripes',
      'side',
      (c) => [
        ?_slot(c, 'stripes', 'side'),
        ..._colours(c, const ['accent', 'accent2']),
      ],
    ),
    VehiclePage(
      'Decal',
      'side',
      (c) => [
        ?_slot(c, 'decal', 'side'),
        ..._optional(c, 'number', 'side', null),
      ],
    ),
    const VehiclePage('Colours', 'full', _allColours),
  ], area: 'paint'),
];

// ------------------------------------------------------------ helpers

/// A row choosing from [results]: left and right step through them, A
/// opens a grid of pictures of the vehicle with each one ([shot]).
ChoiceRow _row(
  VehicleCtx ctx,
  String label,
  List<(String, VehicleDesign, bool)> results, {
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
        picture: () => VehicleThumb(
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

ChoiceRow? _slot(VehicleCtx ctx, String id, String shot) {
  final slot = VehicleKit.slot(id);
  if (slot == null) return null;
  final on = slot.valueIn(ctx.d);
  return _row(
    ctx,
    slot.label,
    [
      for (final o in slot.options)
        (o.label, slot.setIn(ctx.d, o.id), o.id == on),
    ],
    tips: [
      for (final o in slot.options)
        o.note.isEmpty ? o.label : '${o.label} – ${o.note}',
    ],
    shot: shot,
    id: 'part:$id',
  );
}

/// A slot that only matters for some vehicles: its row, or a note why
/// not ([why]; nothing if null).
List<PageRow> _optional(VehicleCtx ctx, String id, String shot, String? why) {
  final slot = VehicleKit.slot(id)!;
  if (slot.when?.call(ctx.d) ?? true) return [?_slot(ctx, id, shot)];
  return [if (why != null) NoteRow(why)];
}

ColourRow _channel(VehicleCtx ctx, VehicleChannel ch) {
  VehicleDesign with_(int? c) => c == null
      ? ctx.d
      : ctx.d.copyWith(colors: {...ctx.d.colors, ch.id: 0xFF000000 | c});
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

List<PageRow> _colours(VehicleCtx ctx, List<String> ids) => [
  for (final id in ids)
    if (VehicleKit.channel(id) case final ch?)
      if (ch.when?.call(ctx.d) ?? true) _channel(ctx, ch),
];

List<PageRow> _colourway(VehicleCtx ctx) => [
  _row(
    ctx,
    'Colourway',
    [
      for (final w in vehicleColorways)
        (w.label, w.applyTo(ctx.d), w.isOn(ctx.d)),
    ],
    shot: 'full',
    id: 'colourway',
  ),
  ..._colours(ctx, const ['body', 'trim']),
];

const _areaLabels = {
  'paint': 'Paint',
  'chassis': 'Chassis',
  'cockpit': 'Cockpit',
  'top': 'Top',
};

List<PageRow> _allColours(VehicleCtx ctx) => [
  for (final a in _areaLabels.entries) ...[
    HeadingRow(a.value),
    ..._colours(ctx, [
      for (final ch in VehicleKit.channels)
        if (ch.area == a.key) ch.id,
    ]),
  ],
];

/// The ready-made vehicles, repaired, and whether [d] is each.
List<(String, VehicleDesign, bool)> readyVehicles(VehicleDesign d) => [
  for (final r in vehiclePresets)
    if (VehicleKit.repair(r) case final ready)
      (r.name, ready, sameVehicle(d, ready)),
];
