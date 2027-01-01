import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadButton;
import 'package:room_kit/room_kit.dart';

import '../rows.dart';
import 'room_buildings.dart';
import 'room_pits.dart';
import 'room_controller.dart';
import 'room_platforms.dart';
import 'room_stage.dart';
import 'room_surround.dart';

/// What a room page needs: the room, how to change it, what to do when
/// an object or a door or window is picked from a grid (go and place
/// it: [onHoldOpening] gets a style id, or 'plain:door' / 'plain:window'),
/// the camera's inside view ([inside], [onInside]), shaping the floor
/// plan ([onShape]: the cursor puts floor in or takes it out), and for
/// Logic: how to start pointing the cursor at link targets ([onPoint])
/// and to ask for a text ([ask]: a title, the text so far, the longest it
/// may be). The Item Creator's saved items ([items]) go in hand by
/// [onHoldItem]; a building's doors lead to [rooms].
class RoomCtx {
  RoomCtx(
    this.controller, {
    required this.onHold,
    ValueChanged<String>? onHoldOpening,
    this.inside = false,
    this.onInside,
    this.onPoint,
    this.onShape,
    this.onSculpt,
    this.onSpots,
    this.onPlace,
    this.onBattleView,
    this.onBattleCameraHere,
    this.ask,
    this.askNumber,
    this.items = const [],
    this.cars = const [],
    List<String> rooms = const [],
    List<String> Function()? roomsOf,
    ValueChanged<Map<String, Object?>>? onHoldItem,
    ValueChanged<Map<String, Object?>>? onHoldCar,
    ValueChanged<PlatformMade>? onHoldPlatform,
  }) : onHoldOpening = onHoldOpening ?? ((_) {}),
       onHoldItem = onHoldItem ?? ((_) {}),
       _roomsOf = roomsOf ?? (() => rooms),
       onHoldCar = onHoldCar ?? ((_) {}),
       onHoldPlatform = onHoldPlatform ?? ((_) {});

  /// By touch: Place's controller buttons, as rows to tap (null: there
  /// are buttons or keys for them).
  final void Function(PadButton b)? onPlace;

  /// The Car Creator's cars to stand as wrecks (saved, then ready-made).
  final List<SavedRoomItem> cars;
  final ValueChanged<Map<String, Object?>> onHoldCar;

  /// Puts a new moving platform in hand and goes to Place.
  final ValueChanged<PlatformMade> onHoldPlatform;
  final RoomController controller;
  final ValueChanged<String> onHold;
  final List<SavedRoomItem> items;

  /// The rooms a building's door can lead to (saved and ready-made
  /// rooms' names): made only for the pages that list them.
  List<String> get rooms => _roomsOf();
  final List<String> Function() _roomsOf;
  final ValueChanged<Map<String, Object?>> onHoldItem;
  final ValueChanged<String> onHoldOpening;
  final bool inside;
  final ValueChanged<bool>? onInside;
  final VoidCallback? onPoint, onShape;

  /// Starts sculpting and painting the terrain (the Terrain page).
  final VoidCallback? onSculpt;

  /// The Battle page: moving the spots, looking through the battle
  /// camera, and making the camera's view the battle camera.
  final VoidCallback? onSpots, onBattleView, onBattleCameraHere;
  final Future<String?> Function(String title, String initial, int max)? ask;

  /// Asks for a number, [now] the one there is.
  final Future<String?> Function(String title, String now)? askNumber;

  RoomDesign get d => controller.design;
  void set(RoomDesign next) => controller.set(next);
}

/// A saved Item Creator item for the Objects page: its name, its design's
/// JSON and its saved picture (null: none).
typedef SavedRoomItem = ({
  String name,
  Map<String, Object?> item,
  Future<Uint8List?>? picture,
});

/// A saved item's picture in the grid (its icon if it has none).
class SavedItemPicture extends StatelessWidget {
  const SavedItemPicture(
    this.picture, {
    super.key,
    this.icon = Icons.category_outlined,
  });
  final Future<Uint8List?>? picture;
  final IconData icon;

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: picture,
    builder: (context, snap) {
      final png = snap.data;
      if (png == null) {
        return Center(child: Icon(icon));
      }
      return Image.memory(
        png,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.none,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => Center(child: Icon(icon)),
      );
    },
  );
}

/// A tab of the Room Creator: its id, name, icon, the camera shot it
/// wants and its rows. (One page each: LB and RB turn the object in
/// Place.)
class RoomCategory {
  const RoomCategory(this.id, this.label, this.icon, this.shot, this.rows);
  final String id, label;
  final IconData icon;
  final String shot;
  final List<PageRow> Function(RoomCtx ctx) rows;
}

final roomCategories = <RoomCategory>[
  RoomCategory('room', 'Room', Icons.crop_square, 'corner', _roomRows),
  RoomCategory('terrain', 'Terrain', Icons.terrain, 'corner', _terrainRows),
  RoomCategory(
    'openings',
    'Openings',
    Icons.door_front_door_outlined,
    'front',
    _openingRows,
  ),
  RoomCategory(
    'objects',
    'Objects',
    Icons.chair_outlined,
    'corner',
    _objectRows,
  ),
  RoomCategory(
    'platforms',
    'Platforms',
    Icons.swap_horiz,
    'corner',
    platformRows,
  ),
  RoomCategory(
    'buildings',
    'Buildings',
    Icons.location_city,
    'corner',
    buildingRows,
  ),
  RoomCategory(
    'surround',
    'Surroundings',
    Icons.landscape_outlined,
    'corner',
    surroundRows,
  ),
  RoomCategory('place', 'Place', Icons.open_with, 'corner', _placeRows),
  RoomCategory('logic', 'Logic', Icons.lightbulb_outline, 'corner', _logicRows),
  RoomCategory(
    'battle',
    'Battle',
    Icons.groups_outlined,
    'battle',
    _battleRows,
  ),
  RoomCategory('spots', 'Spots', Icons.place_outlined, 'corner', _markRows),
];

/// Metres, short: '3m', '2.5m' (a narrow bar has no room for more).
String _metres(double v) {
  final r = (v * 10).round() / 10;
  return r == r.roundToDouble() ? '${r.round()}m' : '${r}m';
}

ChoiceRow _finishRow(
  RoomCtx ctx,
  String label,
  FinishUse use,
  String now,
  RoomDesign Function(String id) apply,
) {
  final list = finishesFor(use);
  return ChoiceRow(label, [
    for (final f in list)
      Choice(
        f.label,
        selected: f.id == now,
        swatch: f.colour,
        pick: () => ctx.set(apply(f.id)),
        picture: () => FinishPicture(f),
      ),
  ], id: 'finish:$label');
}

/// Where Width and Depth stop, in cells, up to [max]: every half metre to
/// 100 m, then every 8 m to 200 m, 16 m to 500 m and 32 m past that (so
/// every size that is whole 96 m tiles is one of them).
@visibleForTesting
List<double> sizeStops(int max) {
  final out = <double>[];
  for (var v = RoomDesign.minSize; v < max;) {
    out.add(v.toDouble());
    final step = v < 200
        ? 1
        : v < 400
        ? 16
        : v < 1000
        ? 32
        : 64;
    v = step == 1 ? v + 1 : (v ~/ step + 1) * step;
  }
  return out..add(max.toDouble());
}

/// The metres in [text] as cells (null: no number).
int? _cellsTyped(String text) {
  final m = double.tryParse(text.trim().replaceAll(',', '.'));
  return m == null || !m.isFinite ? null : (m / RoomDesign.cell).round();
}

/// The room's Width or Depth: small steps while it is small, bigger ones
/// past 100 m, and any size typed.
NumberRow _sizeRow(
  RoomCtx ctx,
  String label,
  int value,
  RoomDesign Function(int cells) apply,
) {
  const min = RoomDesign.minSize;
  final max = RoomDesign.maxSizeFor(ctx.d.outdoor);
  void set(int cells) =>
      ctx.controller.setKeeping(apply(cells), 'Something would no longer fit');
  return NumberRow(
    label,
    value: value.toDouble(),
    min: min.toDouble(),
    max: max.toDouble(),
    stops: sizeStops(max),
    format: (v) => _metres(v * RoomDesign.cell),
    onChanged: (v) => set(v.round()),
    onType: switch (ctx.askNumber) {
      null => null,
      final ask => (_) async {
        String plain(int cells) =>
            _metres(cells * RoomDesign.cell).replaceAll('m', '');
        final range = '${plain(min)} to ${plain(max)}';
        final text = await ask('$label in metres, $range', plain(value));
        if (text == null || text.trim().isEmpty) return;
        final cells = _cellsTyped(text);
        if (cells == null || cells < min || cells > max) {
          ctx.controller.refuse('$label goes from $range metres');
          return;
        }
        set(cells);
      },
    },
  );
}

List<PageRow> _roomRows(RoomCtx ctx) {
  final d = ctx.d;
  return [
    _sizeRow(ctx, 'Width', d.width, (v) => d.copyWith(width: v)),
    _sizeRow(ctx, 'Depth', d.depth, (v) => d.copyWith(depth: v)),
    if (!d.outdoor)
      NumberRow(
        'Height',
        value: d.height,
        min: RoomDesign.minHeight,
        max: RoomDesign.maxHeight,
        steps: ((RoomDesign.maxHeight - RoomDesign.minHeight) * 10).round(),
        format: _metres,
        onChanged: (v) => ctx.controller.setKeeping(
          d.copyWith(height: (v * 10).round() / 10),
          'A deck needs 2m over it',
        ),
      ),
    // (The whole room in one of its two looks: the same things in either,
    // saved with it and in its .glb.)
    ChoiceRow('Look', [
      for (final s in RoomStyle.values)
        Choice(
          s.label,
          selected: d.style == s,
          pick: () => ctx.set(d.copyWith(style: s)),
        ),
    ], id: 'style'),
    ChoiceRow('Space', [
      Choice(
        'Indoors',
        selected: !d.hasSky,
        pick: () => ctx.controller.setKeeping(
          // (Indoors has no outdoor ground: patches, paths and streets
          // go, and the screen says so.)
          d.copyWith(outdoor: false, fence: 0, openSky: false),
          'Something would no longer fit',
        ),
      ),
      Choice(
        'Walled yard',
        selected: d.openSky,
        // (A room with no ceiling, thick walls and a sky: what hung from
        // the ceiling goes, the screen says so and undo brings it back.)
        pick: () =>
            ctx.set(d.copyWith(outdoor: false, fence: 0, openSky: true)),
      ),
      Choice(
        'Outdoors',
        selected: d.outdoor,
        // (Outdoors has no windows and no ceiling: they go, the screen
        // says so and undo brings them back.)
        pick: () => ctx.set(
          d.copyWith(
            outdoor: true,
            openSky: false,
            fence: d.outdoor ? d.fence : 1.0,
          ),
        ),
      ),
    ], id: 'space'),
    if (d.outdoor)
      ChoiceRow('Fence', [
        for (final (v, name) in const [
          (0.0, 'None'),
          (0.6, '0.6m'),
          (1.0, '1m'),
          (1.5, '1.5m'),
          (2.0, '2m'),
        ])
          Choice(
            name,
            selected: d.fence == v,
            // (No fence: its gateways and wall things go, the screen says
            // so and undo brings them back.)
            pick: () => v == 0
                ? ctx.set(d.copyWith(fence: 0))
                : ctx.controller.setKeeping(
                    d.copyWith(fence: v),
                    'Something would no longer fit',
                  ),
          ),
      ], id: 'fence'),
    if (d.hasSky) ...[
      // A time of day in one go: the sky, the light, and the lamps,
      // lit signs and shop fronts on from dusk to dawn (room_kit's
      // time_of_day.dart); the export carries every time for a game to
      // blend between.
      ChoiceRow('Time of day', [
        Choice(
          'None',
          selected: d.time == null,
          pick: () => ctx.set(d.copyWith(time: () => null)),
        ),
        for (final t in DayTime.values)
          Choice(
            t.label,
            selected: d.time == t,
            swatch: t.sky,
            pick: () => ctx.set(withTimeOfDay(d, t)),
          ),
      ], id: 'time'),
      ChoiceRow('Sky', [
        for (final (v, name) in roomSkies)
          Choice(
            name,
            selected: d.sky == v,
            swatch: v,
            pick: () => ctx.set(d.copyWith(sky: v, time: () => null)),
          ),
      ], id: 'sky'),
      // The sky fading to another colour at the horizon (the far fog
      // takes it), and a glow low in it.
      ChoiceRow('Horizon', [
        Choice(
          'Same',
          selected: d.skyFade == null,
          pick: () =>
              ctx.set(d.copyWith(skyFade: () => null, time: () => null)),
        ),
        for (final (v, name) in roomHorizons)
          Choice(
            name,
            selected: d.skyFade?.horizon == v,
            swatch: v,
            pick: () => ctx.set(
              d.copyWith(
                time: () => null,
                skyFade: () => SkyFade(
                  v,
                  glow: d.skyFade?.glow,
                  glowTurn: d.skyFade?.glowTurn ?? 0,
                ),
              ),
            ),
          ),
      ], id: 'horizon'),
      if (d.skyFade case final f?) ...[
        ChoiceRow('Sun glow', [
          for (final (v, name) in roomGlows)
            Choice(
              name,
              selected: f.glow == v,
              swatch: v,
              pick: () => ctx.set(
                d.copyWith(
                  time: () => null,
                  skyFade: () =>
                      SkyFade(f.horizon, glow: v, glowTurn: f.glowTurn),
                ),
              ),
            ),
        ], id: 'glow'),
        if (f.glow != null)
          ChoiceRow('Glow side', [
            for (final (v, name) in const [
              (0.0, 'Back'),
              (90.0, 'Right'),
              (180.0, 'Front'),
              (270.0, 'Left'),
            ])
              Choice(
                name,
                selected: f.glowTurn == v,
                pick: () => ctx.set(
                  d.copyWith(
                    time: () => null,
                    skyFade: () =>
                        SkyFade(f.horizon, glow: f.glow, glowTurn: v),
                  ),
                ),
              ),
          ], id: 'glowSide'),
      ],
    ],
    if (d.outdoor) ...[
      // Snow over everything outdoors: roofs, ledges, things, trees and
      // the ground (room_kit's snow_build.dart).
      ChoiceRow('Snow', [
        for (final (name, v) in RoomDesign.snowLevels)
          Choice(
            name,
            selected: (d.snow - v).abs() < 0.01,
            pick: () => ctx.set(d.copyWith(snow: v)),
          ),
      ], id: 'snow'),
      // Wet after rain: the streets darker and shining, puddles tinted
      // by the lights near them (room_kit's wet_ground.dart, puddles.dart).
      if (d.streets.isNotEmpty && !d.snowy)
        ChoiceRow('After rain', [
          for (final (name, v) in RoomDesign.wetLevels)
            Choice(
              name,
              selected: (d.wet - v).abs() < 0.01,
              pick: () => ctx.set(d.copyWith(wet: v)),
            ),
        ], id: 'wet'),
    ],
    _finishRow(
      ctx,
      d.outdoor ? 'Ground' : 'Floor',
      FinishUse.floor,
      d.floor,
      (id) => d.copyWith(floor: id),
    ),
    if (d.hasWalls)
      _finishRow(
        ctx,
        d.outdoor ? 'Fence look' : 'Walls',
        FinishUse.walls,
        d.walls,
        (id) => d.copyWith(walls: id),
      ),
    if (!d.hasSky && !d.crumbled)
      _finishRow(
        ctx,
        'Ceiling',
        FinishUse.ceiling,
        d.ceiling,
        (id) => d.copyWith(ceiling: id),
      ),
    if (!d.outdoor) ...[..._lampRows(ctx), ..._wallTrimRows(ctx)],
    // (Wall styles for any room: a cave's rock, a ruin's broken tops.)
    if (!d.outdoor) ...[
      SwitchRow(
        'Rough rock walls (a cave)',
        id: 'rough',
        value: d.rough,
        onChanged: (v) => ctx.controller.setKeeping(
          d.copyWith(rough: v),
          'Something on the walls would no longer fit',
        ),
      ),
      SwitchRow(
        d.openSky
            ? 'Crumbled wall tops (a ruin)'
            : 'Crumbled, open to the sky (a ruin)',
        id: 'crumbled',
        value: d.crumbled,
        onChanged: (v) => ctx.controller.setKeeping(
          d.copyWith(crumbled: v),
          'Something on the walls would no longer fit',
        ),
      ),
      // (An arch along the room: a sewer's tunnel, a cellar, a crypt.)
      if (!d.rough && !d.crumbled && !d.openSky)
        SwitchRow(
          'Arched ceiling (a tunnel, a vault)',
          id: 'vaulted',
          value: d.vaulted,
          onChanged: (v) => ctx.controller.setKeeping(
            d.copyWith(vaulted: v),
            'Something on the walls would no longer fit',
          ),
        ),
    ],
    HeadingRow('Floor plan'),
    if (ctx.onShape case final shape?)
      ActionRow(
        'Shape the floor',
        id: 'shape',
        icon: Icons.grid_on,
        run: (_) => shape(),
      ),
    if (d.cut.isNotEmpty)
      ActionRow(
        'Make the whole grid floor',
        id: 'fillPlan',
        icon: Icons.crop_square,
        run: (_) => ctx.controller.fillPlan(),
      ),
    NoteRow(
      d.rectangular
          ? 'A rectangle. Shape the floor to take cells out (an L, a T, '
                'a courtyard): the walls follow the edge.'
          : '${d.floorArea} of ${d.width * d.depth} cells are floor; '
                '${d.wallRuns.length} runs of wall.',
    ),
    if (d.outdoor) ..._groundRows(ctx),
    if (d.outdoor) ..._streetRows(ctx),
    if (d.outdoor) ..._trackRows(ctx),
    if (d.outdoor) ..._arenaRows(ctx),
    ..._deckRows(ctx),
    ...pitRows(ctx),
    if (ctx.onInside case final on?)
      SwitchRow(
        'Inside view (the ceiling shows)',
        id: 'inside',
        value: ctx.inside,
        onChanged: on,
      ),
  ];
}

/// The name of a door or window (its style's, or the plain one's).
String openingName(RoomOpening o) =>
    o.styleInfo?.label ?? (o.kind == OpeningKind.door ? 'Door' : 'Window');

/// The sky colours an outdoor area can have (the world's palette, a
/// little muted: ROOM_STYLE.md).
const roomSkies = <(int, String)>[
  (RoomDesign.defaultSky, 'Clear day'),
  (0xFFB8C4D0, 'Overcast'),
  (0xFFF0A868, 'Sunset'),
  (0xFF8C5CA8, 'Dusk'),
  (0xFF1E2448, 'Night'),
];

/// The colours an outdoor sky can fade to at the horizon.
const roomHorizons = <(int, String)>[
  (0xFFE4E0D8, 'Haze'),
  (0xFFF2C47C, 'Gold'),
  (0xFFF0A890, 'Peach'),
  (0xFFC8A8D8, 'Lilac'),
  (0xFF7CC8C0, 'Teal'),
  (0xFF2A2440, 'Ink'),
];

/// A sky's glow: none, or a warm one soft or strong (its alpha).
const roomGlows = <(int?, String)>[
  (null, 'None'),
  (0x99FFD890, 'Soft'),
  (0xFFFFD890, 'Strong'),
  (0xCCFF8CB4, 'Pink'),
];

/// A run of wall's name: its side, and a number when the side has more
/// than one ('Back 2').
String runLabel(RoomDesign d, WallRun r) {
  final same = [
    for (final x in d.wallRuns)
      if (x.side == r.side) x,
  ];
  return same.length == 1
      ? r.side.label
      : '${r.side.label} ${same.indexOf(r) + 1}';
}

/// The floor finishes with the outdoor grounds first.
List<RoomFinish> _grounds() {
  final all = finishesFor(FinishUse.floor);
  return [
    for (final id in groundFirst) ...all.where((f) => f.id == id),
    ...all.where((f) => !groundFirst.contains(f.id)),
  ];
}

ChoiceRow _groundChoice(
  String label,
  String now,
  String id,
  void Function(String id) pick,
) => ChoiceRow(label, [
  for (final f in _grounds())
    Choice(
      f.label,
      selected: f.id == now,
      swatch: f.colour,
      pick: () => pick(f.id),
      picture: () => FinishPicture(f),
    ),
], id: id);

/// Outdoor ground: patches of another ground (place, size, ground,
/// height, slope) and paths (ground, width, each point), added and
/// removed.
List<PageRow> _groundRows(RoomCtx ctx) {
  final d = ctx.d;
  final c = ctx.controller;
  void change(RoomDesign next) =>
      c.setKeeping(next, 'Something standing there would no longer fit');
  String steps(double v) => v == 0
      ? 'level'
      : '${v > 0 ? '+' : '−'}${(v.abs() * 100).round() / 100}m';
  final rows = <PageRow>[
    if (d.terrain != null) ...[
      HeadingRow('Ground'),
      NoteRow(
        'The terrain shapes and paints the ground: the Terrain page. '
        'Paths lie on it.',
      ),
    ] else ...[
      HeadingRow('Ground patches'),
      if (d.areas.length < RoomDesign.maxAreas)
        ActionRow(
          'Add a patch',
          id: 'addArea',
          icon: Icons.texture,
          run: (_) {
            final w = (d.width ~/ 4).clamp(2, 24),
                dp = (d.depth ~/ 4).clamp(2, 24);
            change(
              d.copyWith(
                areas: [
                  ...d.areas,
                  GroundArea(
                    id: d.freeId('area'),
                    x: (d.width - w) ~/ 2,
                    z: (d.depth - dp) ~/ 2,
                    width: w,
                    depth: dp,
                  ),
                ],
              ),
            );
          },
        ),
      NoteRow(
        d.areas.isEmpty
            ? 'A patch is another ground over part of the area (dirt, sand, '
                  'asphalt...), raised or sunk as a step, or sloped.'
            : 'A step of 0.25m is walked up; higher is a ledge. Later '
                  'patches lie on top.',
      ),
    ],
  ];
  for (final (i, a) in d.areas.indexed) {
    NumberRow? range(
      String label,
      String id,
      int value,
      int min,
      int max,
      GroundArea Function(int v) apply,
    ) => max <= min
        ? null
        : NumberRow(
            label,
            id: '$id:${a.id}',
            value: value.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            steps: max - min,
            format: (v) => _metres(v * RoomDesign.cell),
            onChanged: (v) => change(d.withArea(apply(v.round()))),
          );
    final name = roomFinish(a.ground, FinishUse.floor).label;
    rows.addAll([
      HeadingRow(
        'Patch ${i + 1} · $name · '
        '${a.slope == null ? steps(a.height) : 'slope'}',
      ),
      _groundChoice(
        'Ground',
        a.ground,
        'areaGround:${a.id}',
        (g) => change(d.withArea(a.copyWith(ground: g))),
      ),
      ?range(
        'Across',
        'areaX',
        a.x,
        0,
        d.width - a.width,
        (v) => a.copyWith(x: v),
      ),
      ?range(
        'Back to front',
        'areaZ',
        a.z,
        0,
        d.depth - a.depth,
        (v) => a.copyWith(z: v),
      ),
      ?range(
        'Width',
        'areaW',
        a.width,
        GroundArea.minSize,
        d.width - a.x,
        (v) => a.copyWith(width: v),
      ),
      ?range(
        'Depth',
        'areaD',
        a.depth,
        GroundArea.minSize,
        d.depth - a.z,
        (v) => a.copyWith(depth: v),
      ),
      NumberRow(
        a.slope == null ? 'Height' : 'Low edge',
        id: 'areaH:${a.id}',
        value: a.height,
        min: GroundArea.minHeight,
        max: GroundArea.maxHeight,
        steps: ((GroundArea.maxHeight - GroundArea.minHeight) / GroundArea.step)
            .round(),
        format: steps,
        onChanged: (v) => change(d.withArea(a.copyWith(height: v))),
      ),
      ChoiceRow('Slope', [
        Choice(
          'Flat',
          selected: a.slope == null,
          pick: () => change(d.withArea(a.copyWith(slope: () => null))),
        ),
        for (final w in RoomWall.values)
          Choice(
            'Up to the ${w.label.toLowerCase()}',
            selected: a.slope == w,
            pick: () => change(d.withArea(a.copyWith(slope: () => w))),
          ),
      ], id: 'areaSlope:${a.id}'),
      if (a.slope != null)
        NumberRow(
          'Rise',
          id: 'areaRise:${a.id}',
          value: a.rise,
          min: GroundArea.minRise,
          max: GroundArea.maxRise,
          steps: ((GroundArea.maxRise - GroundArea.minRise) / GroundArea.step)
              .round(),
          format: _metres,
          onChanged: (v) => change(d.withArea(a.copyWith(rise: v))),
        ),
      ActionRow(
        'Remove patch',
        id: 'removeArea:${a.id}',
        icon: Icons.delete_outline,
        run: (_) => change(
          d.copyWith(
            areas: [
              for (final x in d.areas)
                if (x.id != a.id) x,
            ],
          ),
        ),
      ),
    ]);
  }
  rows.addAll([
    HeadingRow('Paths'),
    if (d.paths.length < RoomDesign.maxPaths)
      ActionRow(
        'Add a path',
        id: 'addPath',
        icon: Icons.timeline,
        run: (_) {
          final z = d.depth ~/ 2;
          ctx.set(
            d.copyWith(
              paths: [
                ...d.paths,
                RoomPath(
                  id: d.freeId('path'),
                  points: [(d.width ~/ 4, z), (d.width * 3 ~/ 4, z)],
                ),
              ],
            ),
          );
        },
      ),
    NoteRow(
      d.paths.isEmpty
          ? 'A path is a strip of ground through points, lying on the '
                'ground over steps and slopes.'
          : 'Move each point; add points to turn corners.',
    ),
  ]);
  for (final (i, p) in d.paths.indexed) {
    void setPath(RoomPath n) => ctx.set(d.withPath(n));
    rows.addAll([
      HeadingRow(
        'Path ${i + 1} · ${roomFinish(p.ground, FinishUse.floor).label} · '
        '${p.points.length} points',
      ),
      _groundChoice(
        'Ground',
        p.ground,
        'pathGround:${p.id}',
        (g) => setPath(p.copyWith(ground: g)),
      ),
      NumberRow(
        'Width',
        id: 'pathW:${p.id}',
        value: p.width.toDouble(),
        min: RoomPath.minWidth.toDouble(),
        max: RoomPath.maxWidth.toDouble(),
        steps: RoomPath.maxWidth - RoomPath.minWidth,
        format: (v) => _metres(v * RoomDesign.cell),
        onChanged: (v) => setPath(p.copyWith(width: v.round())),
      ),
      // (Exported as a shortcut off the roads: where it leaves and
      // rejoins them and what stands in its way, room_kit's
      // road_stunts.dart.)
      SwitchRow(
        'A shortcut',
        id: 'pathShortcut:${p.id}',
        value: p.shortcut,
        onChanged: (v) => setPath(p.copyWith(shortcut: v)),
      ),
    ]);
    for (final (k, (px, pz)) in p.points.indexed) {
      rows.addAll([
        NumberRow(
          'Point ${k + 1} across',
          id: 'pathX:${p.id}:$k',
          value: px.toDouble(),
          min: 0,
          max: (d.width - 1).toDouble(),
          steps: d.width - 1,
          format: (v) => _metres(v * RoomDesign.cell),
          onChanged: (v) => setPath(p.withPoint(k, (v.round(), pz))),
        ),
        NumberRow(
          'Point ${k + 1} back to front',
          id: 'pathZ:${p.id}:$k',
          value: pz.toDouble(),
          min: 0,
          max: (d.depth - 1).toDouble(),
          steps: d.depth - 1,
          format: (v) => _metres(v * RoomDesign.cell),
          onChanged: (v) => setPath(p.withPoint(k, (px, v.round()))),
        ),
      ]);
    }
    if (p.points.length < RoomPath.maxPoints) {
      rows.add(
        ActionRow(
          'Add a point',
          id: 'addPoint:${p.id}',
          icon: Icons.add_location_alt_outlined,
          run: (_) {
            // (On past the last point, the way the path was going.)
            final (lx, lz) = p.points.last;
            final (bx, bz) = p.points[p.points.length - 2];
            final dx = (lx - bx).sign * 8, dz = (lz - bz).sign * 8;
            setPath(
              p.copyWith(
                points: [
                  ...p.points,
                  (
                    (lx + dx).clamp(0, d.width - 1),
                    (lz + dz).clamp(0, d.depth - 1),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }
    if (p.points.length > 2) {
      rows.add(
        ActionRow(
          'Remove the last point',
          id: 'removePoint:${p.id}',
          icon: Icons.remove_circle_outline,
          run: (_) => setPath(
            p.copyWith(points: p.points.sublist(0, p.points.length - 1)),
          ),
        ),
      );
    }
    rows.add(
      ActionRow(
        'Remove path',
        id: 'removePath:${p.id}',
        icon: Icons.delete_outline,
        run: (_) => ctx.set(
          d.copyWith(
            paths: [
              for (final x in d.paths)
                if (x.id != p.id) x,
            ],
          ),
        ),
      ),
    );
  }
  return rows;
}

/// The streets (outdoors): add one; each one's style, lines, sizes and
/// points, removing.
/// Arenas (room_kit arena.dart): a floor with banked sides, a ring wall
/// and gates, worked into the area's terrain (adding one gives the area a
/// terrain).
List<PageRow> _arenaRows(RoomCtx ctx) {
  final d = ctx.d, c = ctx.controller;
  void change(RoomDesign next) =>
      c.setKeeping(next, 'Something standing there would no longer fit');
  void setArena(RoomArena n) => change(
    d.copyWith(
      arenas: [for (final x in d.arenas) x.id == n.id ? n.fittedTo(d) : x],
    ),
  );
  String deg(double v) => '${v.round()}°';
  String cells(double v) => _metres(v * RoomDesign.cell);
  final widest = math.max(d.widthM, d.depthM).clamp(100.0, RoomArena.maxSize);
  // (A floor as high as any of the land, and a pit under all of it.)
  final (low, high) = d.sculpted?.span ?? (0.0, 0.0);
  final rows = <PageRow>[
    HeadingRow('Arenas'),
    // (The smallest, with its banks round it, has to fit.)
    if (math.min(d.widthM, d.depthM) < 40)
      NoteRow('An arena needs an area at least 40 m by 40 m.')
    else if (d.arenas.length < d.limits.arenas)
      ActionRow(
        'Add an arena',
        id: 'addArena',
        icon: Icons.stadium_outlined,
        run: (_) {
          // (As big as fits, its bank inside the area.)
          double fit(double size) =>
              math.max(RoomArena.minSize, math.min(60, size - 26));
          final w = fit(d.widthM);
          final arena = RoomArena(
            id: d.freeId('arena'),
            x: d.width ~/ 2,
            z: d.depth ~/ 2,
            width: w,
            length: math.min(
              math.max(RoomArena.minSize, w * 0.75),
              fit(d.depthM),
            ),
          ).fittedTo(d);
          final land = d.sculpted;
          change(
            d.copyWith(
              terrain: land != null
                  ? null
                  : () => terrainFrom(
                      d,
                      (x, z) => groundHeight(d, x, z),
                      (x, z) => groundFinishHere(d, x, z),
                    ),
              areas: land != null ? null : const [],
              arenas: [...d.arenas, arena],
            ),
          );
        },
      ),
    NoteRow(
      d.arenas.isEmpty
          ? 'An arena is a floor closed in by banked sides that throw cars '
                'back, with a wall round its rim and gates to come in by. A '
                'game gets its edge, walls, gates, start places and respawn '
                'places in the export.'
          : 'The land under an arena is kept: take the arena away and it '
                'comes back. Ramps, floodlight towers, wrecks and pools go '
                'in as any other thing does; start places keep clear of '
                'them.',
    ),
  ];
  for (final (i, a) in d.arenas.indexed) {
    NumberRow size(
      String label,
      String key,
      double value,
      double min,
      double max,
      double step,
      RoomArena Function(double) put, {
      String Function(double)? format,
    }) => NumberRow(
      label,
      id: 'arena$key:${a.id}',
      value: value.clamp(min, max),
      min: min,
      max: max,
      steps: ((max - min) / step).round(),
      format: format ?? _metres,
      onChanged: (v) => setArena(put(v)),
    );
    ChoiceRow ways(
      String label,
      String key,
      String object,
      String? now,
      void Function(String?) put,
    ) => ChoiceRow(label, [
      Choice('As made', selected: now == null, pick: () => put(null)),
      for (final w in colourwaysOf(roomObjectType(object)!))
        Choice(w.label, selected: now == w.id, pick: () => put(w.id)),
    ], id: 'arena$key:${a.id}');
    final problem = arenaProblem(d, a);
    final drawn = a.outline == ArenaOutline.drawn;
    rows.addAll([
      HeadingRow(
        'Arena ${i + 1} · ${a.outline.label}'
        '${drawn ? '' : ' · ${_metres(a.width)} × ${_metres(a.length)}'}',
      ),
      if (problem != null) NoteRow(problem),
      ChoiceRow('Outline', [
        for (final v in ArenaOutline.values)
          Choice(
            v.label,
            selected: a.outline == v,
            pick: () {
              if (v != ArenaOutline.drawn || a.points.length >= 3) {
                setArena(a.copyWith(outline: v));
                return;
              }
              // (Drawn: six corners round it to move about.)
              setArena(
                a.copyWith(
                  outline: v,
                  points: [
                    for (var k = 0; k < 6; k++)
                      (
                        a.x +
                            (math.cos(k * math.pi / 3) *
                                    a.width /
                                    2 /
                                    RoomDesign.cell)
                                .round(),
                        a.z +
                            (math.sin(k * math.pi / 3) *
                                    a.length /
                                    2 /
                                    RoomDesign.cell)
                                .round(),
                      ),
                  ],
                ),
              );
            },
          ),
      ], id: 'arenaOutline:${a.id}'),
      if (drawn) ...[
        for (final (k, (px, pz)) in a.points.indexed)
          for (final across in const [true, false])
            NumberRow(
              'Corner ${k + 1} ${across ? 'across' : 'back to front'}',
              id: 'arenaPoint${across ? 'X' : 'Z'}:${a.id}:$k',
              value: (across ? px : pz).toDouble(),
              min: 0,
              max: ((across ? d.width : d.depth) - 1).toDouble(),
              steps: (across ? d.width : d.depth) - 1,
              format: cells,
              onChanged: (v) => setArena(
                a.copyWith(
                  points: [
                    for (final (j, q) in a.points.indexed)
                      if (j != k)
                        q
                      else if (across)
                        (v.round(), q.$2)
                      else
                        (q.$1, v.round()),
                  ],
                ),
              ),
            ),
        if (a.points.length < 16)
          ActionRow(
            'Add a corner',
            id: 'arenaAddPoint:${a.id}',
            icon: Icons.add_location_alt_outlined,
            run: (_) {
              final (ax, az) = a.points.last;
              final (bx, bz) = a.points.first;
              setArena(
                a.copyWith(
                  points: [...a.points, ((ax + bx) ~/ 2, (az + bz) ~/ 2)],
                ),
              );
            },
          ),
        if (a.points.length > 3)
          ActionRow(
            'Remove the last corner',
            id: 'arenaDropPoint:${a.id}',
            icon: Icons.wrong_location_outlined,
            run: (_) => setArena(
              a.copyWith(points: a.points.sublist(0, a.points.length - 1)),
            ),
          ),
      ] else ...[
        NumberRow(
          'Middle across',
          id: 'arenaX:${a.id}',
          value: a.x.toDouble(),
          min: 0,
          max: (d.width - 1).toDouble(),
          steps: d.width - 1,
          format: cells,
          onChanged: (v) => setArena(a.copyWith(x: v.round())),
        ),
        NumberRow(
          'Middle back to front',
          id: 'arenaZ:${a.id}',
          value: a.z.toDouble(),
          min: 0,
          max: (d.depth - 1).toDouble(),
          steps: d.depth - 1,
          format: cells,
          onChanged: (v) => setArena(a.copyWith(z: v.round())),
        ),
        size(
          'Floor across',
          'W',
          a.width,
          RoomArena.minSize,
          widest,
          1,
          (v) => a.copyWith(width: v),
        ),
        size(
          'Floor back to front',
          'L',
          a.length,
          RoomArena.minSize,
          widest,
          1,
          (v) => a.copyWith(length: v),
        ),
        size(
          'Turned',
          'Turn',
          a.turn,
          0,
          355,
          5,
          (v) => a.copyWith(turn: v),
          format: deg,
        ),
      ],
      size(
        'Floor height (below 0: a pit)',
        'Level',
        a.level,
        math.min(RoomArena.minLevel, low.floorToDouble() + RoomArena.minLevel),
        math.max(RoomArena.maxLevel, high.ceilToDouble() + RoomArena.maxLevel),
        0.25,
        (v) => a.copyWith(level: v),
      ),
      size(
        'Bank height',
        'Bank',
        a.bank,
        0,
        RoomArena.maxBank,
        0.25,
        (v) => a.copyWith(bank: v),
      ),
      size(
        'Bank width',
        'BankW',
        a.bankWidth,
        RoomArena.minBankWidth,
        RoomArena.maxBankWidth,
        0.5,
        (v) => a.copyWith(bankWidth: v),
      ),
      size(
        'Flat top behind the bank',
        'Crest',
        a.crest,
        RoomArena.minCrest,
        RoomArena.maxCrest,
        0.5,
        (v) => a.copyWith(crest: v),
      ),
      ChoiceRow('A road round the flat top', [
        for (final (g, label) in const [
          ('', 'None'),
          ('phDirt', 'Dirt'),
          ('phMud', 'Mud'),
          ('phGravel', 'Gravel'),
          ('phSand', 'Sand'),
          ('phAsphalt', 'Asphalt'),
          ('phConcrete', 'Concrete'),
        ])
          Choice(
            label,
            selected: a.rim == g,
            pick: () => setArena(
              a.copyWith(
                rim: g,
                // (Wide enough for a car each way.)
                crest: g.isEmpty ? null : math.max(a.crest, 6),
              ),
            ),
          ),
      ], id: 'arenaRim:${a.id}'),
      size(
        'Openings in the rim to drop in by',
        'Drops',
        a.drops.toDouble(),
        0,
        RoomArena.maxDrops.toDouble(),
        1,
        (v) => a.copyWith(drops: v.round()),
        format: (v) => '${v.round()}',
      ),
      if (a.drops > 0) ...[
        size(
          'First opening, turned',
          'DropTurn',
          a.dropTurn,
          0,
          355,
          5,
          (v) => a.copyWith(dropTurn: v),
          format: deg,
        ),
        size(
          'Opening width',
          'DropW',
          a.dropWidth,
          RoomArena.minDrop,
          RoomArena.maxDrop,
          1,
          (v) => a.copyWith(dropWidth: v),
        ),
        size(
          'Rim lowered there',
          'DropLow',
          a.dropLow,
          0,
          1,
          0.1,
          (v) => a.copyWith(dropLow: v),
          format: (v) => '${(v * 100).round()}%',
        ),
      ],
      size(
        'Bumps',
        'Bumps',
        a.bumps,
        0,
        RoomArena.maxBumps,
        0.05,
        (v) => a.copyWith(bumps: v),
      ),
      _groundChoice('Floor', a.floor, 'arenaFloor:${a.id}', (g) {
        setArena(a.copyWith(floor: g));
      }),
      ChoiceRow('Patches on the floor', [
        Choice(
          'None',
          selected: a.patches.isEmpty,
          pick: () => setArena(a.copyWith(patches: '')),
        ),
        for (final (g, label) in const [
          ('phMud', 'Wet mud'),
          ('phEarth', 'Bare earth'),
          ('phDirt', 'Dirt'),
          ('phGravel', 'Gravel'),
          ('phSand', 'Sand'),
          ('phGrass', 'Grass'),
        ])
          Choice(
            label,
            selected: a.patches == g,
            pick: () => setArena(a.copyWith(patches: g)),
          ),
      ], id: 'arenaPatches:${a.id}'),
      _groundChoice('Banks', a.side, 'arenaSide:${a.id}', (g) {
        setArena(a.copyWith(side: g));
      }),
      ChoiceRow('Wall round it', [
        for (final v in ArenaWall.values)
          Choice(
            v.label,
            selected: a.wall == v,
            pick: () =>
                setArena(a.copyWith(wall: v, wallColourway: () => null)),
          ),
      ], id: 'arenaWall:${a.id}'),
      if (a.wall != ArenaWall.none) ...[
        ways(
          'Wall colours',
          'WallWay',
          a.wall.object,
          a.wallColourway,
          (w) => setArena(a.copyWith(wallColourway: () => w)),
        ),
        SwitchRow(
          'Wall at the foot of the bank',
          id: 'arenaWallFoot:${a.id}',
          value: a.wallAtFoot,
          onChanged: (v) => setArena(a.copyWith(wallAtFoot: v)),
        ),
      ],
      size(
        'Gates',
        'Gates',
        a.gates.toDouble(),
        0,
        RoomArena.maxGates.toDouble(),
        1,
        (v) => a.copyWith(gates: v.round()),
        format: (v) => '${v.round()}',
      ),
      if (a.gates > 0) ...[
        ChoiceRow('At the gates', [
          for (final v in ArenaGate.values)
            Choice(
              v.label,
              selected: a.gate == v,
              pick: () => setArena(a.copyWith(gate: v)),
            ),
        ], id: 'arenaGate:${a.id}'),
        size(
          'First gate, turned',
          'GateTurn',
          a.gateTurn,
          0,
          355,
          5,
          (v) => a.copyWith(gateTurn: v),
          format: deg,
        ),
        size(
          'Gate width',
          'GateW',
          a.gateWidth,
          RoomArena.minGate,
          RoomArena.maxGate,
          0.5,
          (v) => a.copyWith(gateWidth: v),
        ),
        if (a.gate != ArenaGate.open)
          ways(
            'Arch colours',
            'GateWay',
            'arArch',
            a.gateColourway,
            (w) => setArena(a.copyWith(gateColourway: () => w)),
          ),
      ],
      ChoiceRow('In its middle', [
        for (final v in ArenaMiddle.values)
          Choice(
            v.label,
            selected: a.middle == v,
            pick: () => setArena(a.copyWith(middle: v)),
          ),
      ], id: 'arenaMiddle:${a.id}'),
      if (a.middle != ArenaMiddle.none) ...[
        size(
          a.middle == ArenaMiddle.crater ? 'Its depth' : 'Its height',
          'MiddleH',
          a.middleHeight,
          RoomArena.minMiddleHeight,
          RoomArena.maxMiddleHeight,
          0.1,
          (v) => a.copyWith(middleHeight: v),
        ),
        size(
          'Its size',
          'MiddleS',
          a.middleSize,
          RoomArena.minMiddle,
          RoomArena.maxMiddle,
          1,
          (v) => a.copyWith(middleSize: v),
        ),
      ],
      size(
        'Start places',
        'Starts',
        a.starts.toDouble(),
        RoomArena.minStarts.toDouble(),
        RoomArena.maxStarts.toDouble(),
        1,
        (v) => a.copyWith(starts: v.round()),
        format: (v) => '${v.round()}',
      ),
      ActionRow(
        'Remove the arena',
        id: 'removeArena:${a.id}',
        icon: Icons.delete_outline,
        run: (_) => change(
          d.copyWith(
            arenas: [
              for (final x in d.arenas)
                if (x.id != a.id) x,
            ],
          ),
        ),
      ),
    ]);
  }
  return rows;
}

/// Race tracks (room_kit tracks.dart): a start, its look, and its pieces
/// end to end (straights, curves, banks, ramps, jumps, width changes,
/// boost pads, barriers), added, changed and removed.
List<PageRow> _trackRows(RoomCtx ctx) {
  final d = ctx.d;
  final c = ctx.controller;
  void change(RoomDesign next) =>
      c.setKeeping(next, 'Something standing there would no longer fit');
  void setTrack(RoomTrack n) => change(
    d.copyWith(
      tracks: [for (final x in d.tracks) x.id == n.id ? n.fittedTo(d) : x],
    ),
  );
  String deg(double v) => '${v.round()}°';
  final rows = <PageRow>[
    HeadingRow('Race tracks'),
    if (d.tracks.length < maxTracks)
      ActionRow(
        'Add a track',
        id: 'addTrack',
        icon: Icons.flag_outlined,
        run: (_) {
          // (A small oval in the middle of the area, as big as fits.)
          final r = math.min(16.0, math.max(6.0, d.widthM / 2 - 12));
          final side = math.max(4.0, math.min(40.0, d.depthM - 2 * r - 16));
          change(
            d.copyWith(
              tracks: [
                ...d.tracks,
                RoomTrack(
                  id: d.freeId('track'),
                  x: (d.width ~/ 2 - (r / RoomDesign.cell).round()).clamp(
                    0,
                    d.width - 1,
                  ),
                  z: (d.depth ~/ 2 - (side / 2 / RoomDesign.cell).round())
                      .clamp(0, d.depth - 1),
                  pieces: [
                    TrackPiece(length: side),
                    TrackPiece(
                      kind: TrackPieceKind.curve,
                      radius: r,
                      angle: -180,
                    ),
                    TrackPiece(length: side),
                    TrackPiece(
                      kind: TrackPieceKind.curve,
                      radius: r,
                      angle: -180,
                    ),
                  ],
                ).fittedTo(d),
              ],
            ),
          );
        },
      ),
    NoteRow(
      d.tracks.isEmpty
          ? 'A race track is made of pieces laid end to end from its start '
                'line: straights, curves, banked curves, ramps, jumps and '
                'boost pads, with barriers along its sides. A game gets its '
                'checkpoints, racing line, grid, respawn points and barriers '
                'in the export.'
          : 'Each piece starts where the last one ends. A loop closes when '
                'its last piece comes back to the start line.',
    ),
  ];
  for (final (i, t) in d.tracks.indexed) {
    void setPiece(int k, TrackPiece p) => setTrack(
      t.copyWith(
        pieces: [for (final (j, q) in t.pieces.indexed) j == k ? p.fitted : q],
      ),
    );
    final problem = trackProblem(d, t);
    rows.addAll([
      HeadingRow(
        'Track ${i + 1} · ${t.pieces.length} pieces'
        '${t.closed ? ' · ${t.laps} laps' : ' · a stage'}',
      ),
      if (problem != null) NoteRow(problem),
      _groundChoice('Surface', t.surface, 'trackSurface:${t.id}', (g) {
        setTrack(t.copyWith(surface: g));
      }),
      ChoiceRow('Road look', [
        for (final style in StreetStyle.values)
          Choice(
            '${style.label} streets\' road',
            selected: t.surface == streetFinishes(style).$1,
            pick: () => setTrack(t.copyWith(surface: streetFinishes(style).$1)),
          ),
      ], id: 'trackRoad:${t.id}'),
      NumberRow(
        'Width',
        id: 'trackW:${t.id}',
        value: t.width,
        min: RoomTrack.minWidth,
        max: RoomTrack.maxWidth,
        steps: ((RoomTrack.maxWidth - RoomTrack.minWidth) * 2).round(),
        format: _metres,
        onChanged: (v) => setTrack(t.copyWith(width: v)),
      ),
      ChoiceRow('Kerbs on the curves', [
        for (final v in TrackKerbs.values)
          Choice(
            v.label,
            selected: t.kerbs == v,
            swatch: v == TrackKerbs.none ? null : v.colour,
            pick: () => setTrack(t.copyWith(kerbs: v)),
          ),
      ], id: 'trackKerbs:${t.id}'),
      for (final right in const [false, true])
        ChoiceRow(right ? 'Right side' : 'Left side', [
          for (final v in TrackSide.values)
            Choice(
              v.label,
              selected: (right ? t.right : t.left) == v,
              pick: () =>
                  setTrack(right ? t.copyWith(right: v) : t.copyWith(left: v)),
            ),
        ], id: 'trackSide:${t.id}:${right ? 'r' : 'l'}'),
      SwitchRow(
        'In the sky',
        id: 'trackFloats:${t.id}',
        value: t.floats,
        onChanged: (v) => setTrack(t.copyWith(floats: v)),
      ),
      if (t.anyFloats) ..._skyRows(t, (v) => setTrack(t.copyWith(sky: v))),
      SwitchRow(
        'Edge lines',
        id: 'trackLines:${t.id}',
        value: t.lines,
        onChanged: (v) => setTrack(t.copyWith(lines: v)),
      ),
      SwitchRow(
        'Chevron boards on the curves',
        id: 'trackChevrons:${t.id}',
        value: t.chevrons,
        onChanged: (v) => setTrack(t.copyWith(chevrons: v)),
      ),
      SwitchRow(
        'Start/finish gantry',
        id: 'trackGantry:${t.id}',
        value: t.gantry,
        onChanged: (v) => setTrack(t.copyWith(gantry: v)),
      ),
      if (t.gantry)
        ChoiceRow('Banner', [
          for (final v in TrackBanner.values)
            Choice(
              v.label,
              selected: t.banner == v,
              pick: () => setTrack(t.copyWith(banner: v)),
            ),
        ], id: 'trackBanner:${t.id}'),
      SwitchRow(
        'A loop (laps)',
        id: 'trackClosed:${t.id}',
        value: t.closed,
        onChanged: (v) => setTrack(t.copyWith(closed: v)),
      ),
      if (t.closed)
        NumberRow(
          'Laps',
          id: 'trackLaps:${t.id}',
          value: t.laps.toDouble(),
          min: 1,
          max: 20,
          steps: 19,
          format: (v) => '${v.round()}',
          onChanged: (v) => setTrack(t.copyWith(laps: v.round())),
        ),
      NumberRow(
        'Start grid',
        id: 'trackGrid:${t.id}',
        value: t.grid.toDouble(),
        min: 0,
        max: RoomTrack.maxGrid.toDouble(),
        steps: RoomTrack.maxGrid,
        format: (v) => v == 0 ? 'none' : '${v.round()} cars',
        onChanged: (v) => setTrack(t.copyWith(grid: v.round())),
      ),
      NumberRow(
        'Start across',
        id: 'trackX:${t.id}',
        value: t.x.toDouble(),
        min: 0,
        max: (d.width - 1).toDouble(),
        steps: d.width - 1,
        format: (v) => _metres(v * RoomDesign.cell),
        onChanged: (v) => setTrack(t.copyWith(x: v.round())),
      ),
      NumberRow(
        'Start back to front',
        id: 'trackZ:${t.id}',
        value: t.z.toDouble(),
        min: 0,
        max: (d.depth - 1).toDouble(),
        steps: d.depth - 1,
        format: (v) => _metres(v * RoomDesign.cell),
        onChanged: (v) => setTrack(t.copyWith(z: v.round())),
      ),
      NumberRow(
        'Start heading',
        id: 'trackHeading:${t.id}',
        value: t.heading.toDouble(),
        min: 0,
        max: 345,
        steps: 23,
        format: deg,
        onChanged: (v) => setTrack(t.copyWith(heading: v.round())),
      ),
    ]);
    for (final (k, p) in t.pieces.indexed) {
      final curve = p.kind == TrackPieceKind.curve;
      final jump = p.kind == TrackPieceKind.jump;
      rows.addAll([
        HeadingRow(
          'Piece ${k + 1} · ${p.kind.label}'
          '${curve ? ' ${p.angle > 0 ? 'right' : 'left'} ${deg(p.angle.abs())}' : ''}'
          ' · ${_metres(p.lengthM)}',
        ),
        ChoiceRow('Kind', [
          for (final v in TrackPieceKind.values)
            Choice(
              v.label,
              selected: p.kind == v,
              pick: () => setPiece(
                k,
                p.copyWith(
                  kind: v,
                  angle: v == TrackPieceKind.curve && p.angle == 0 ? 90 : null,
                  length: v == TrackPieceKind.jump ? 18 : null,
                ),
              ),
            ),
        ], id: 'trackKind:${t.id}:$k'),
        if (curve) ...[
          NumberRow(
            'Turn (left − / right +)',
            id: 'trackAngle:${t.id}:$k',
            value: p.angle,
            min: -TrackPiece.maxAngle,
            max: TrackPiece.maxAngle,
            steps: 24,
            format: deg,
            onChanged: (v) => setPiece(k, p.copyWith(angle: v)),
          ),
          NumberRow(
            'Radius',
            id: 'trackRadius:${t.id}:$k',
            value: p.radius,
            min: TrackPiece.minRadius,
            max: TrackPiece.maxRadius,
            steps: 147,
            format: _metres,
            onChanged: (v) => setPiece(k, p.copyWith(radius: v)),
          ),
          NumberRow(
            'Banking',
            id: 'trackBank:${t.id}:$k',
            value: p.bank,
            min: 0,
            max: TrackPiece.maxBank,
            steps: 15,
            format: (v) => v == 0 ? 'flat' : deg(v),
            onChanged: (v) => setPiece(k, p.copyWith(bank: v)),
          ),
        ] else
          NumberRow(
            'Length',
            id: 'trackLen:${t.id}:$k',
            value: p.length,
            min: jump ? TrackPiece.minJump : TrackPiece.minLength,
            max: jump ? TrackPiece.maxJump : TrackPiece.maxLength,
            steps: jump ? 48 : 196,
            format: _metres,
            onChanged: (v) => setPiece(k, p.copyWith(length: v)),
          ),
        if (jump)
          NumberRow(
            'Kicker height',
            id: 'trackJumpH:${t.id}:$k',
            value: p.height,
            min: TrackPiece.minHeight,
            max: TrackPiece.maxHeightFor(p.length),
            steps: 16,
            format: _metres,
            onChanged: (v) => setPiece(k, p.copyWith(height: v)),
          )
        else
          NumberRow(
            'Rise (down − / up +)',
            id: 'trackRise:${t.id}:$k',
            value: p.rise,
            min: -TrackPiece.maxRiseFor(p.lengthM),
            max: TrackPiece.maxRiseFor(p.lengthM),
            steps: 20,
            format: (v) => v.abs() < 0.01
                ? 'level'
                : '${v > 0 ? '+' : '−'}${_metres(v.abs())}',
            onChanged: (v) => setPiece(k, p.copyWith(rise: v)),
          ),
        // (One step under the narrowest: as before.)
        NumberRow(
          'Width at its end',
          id: 'trackPieceW:${t.id}:$k',
          value: p.width ?? RoomTrack.minWidth - 0.5,
          min: RoomTrack.minWidth - 0.5,
          max: RoomTrack.maxWidth,
          steps: ((RoomTrack.maxWidth - RoomTrack.minWidth) * 2).round() + 1,
          format: (v) => v < RoomTrack.minWidth ? 'as before' : _metres(v),
          onChanged: (v) => setPiece(
            k,
            p.copyWith(width: () => v < RoomTrack.minWidth ? null : v),
          ),
        ),
        ChoiceRow('Where it runs', [
          for (final (label, v) in const [
            ('As the track', null),
            ('In the sky', true),
            ('On the ground', false),
          ])
            Choice(
              label,
              selected: p.floats == v,
              pick: () => setPiece(k, p.copyWith(floats: () => v)),
            ),
        ], id: 'trackPieceFloats:${t.id}:$k'),
        if (!jump)
          SwitchRow(
            'Boost pad',
            id: 'trackBoost:${t.id}:$k',
            value: p.boost,
            onChanged: (v) => setPiece(k, p.copyWith(boost: v)),
          ),
        for (final right in const [false, true])
          ChoiceRow(right ? 'Its right side' : 'Its left side', [
            Choice(
              'As the track',
              selected: (right ? p.right : p.left) == null,
              pick: () => setPiece(
                k,
                right
                    ? p.copyWith(right: () => null)
                    : p.copyWith(left: () => null),
              ),
            ),
            for (final v in TrackSide.values)
              Choice(
                v.label,
                selected: (right ? p.right : p.left) == v,
                pick: () => setPiece(
                  k,
                  right
                      ? p.copyWith(right: () => v)
                      : p.copyWith(left: () => v),
                ),
              ),
          ], id: 'trackPieceSide:${t.id}:$k:${right ? 'r' : 'l'}'),
        ActionRow(
          'Remove this piece',
          id: 'removeTrackPiece:${t.id}:$k',
          icon: Icons.remove_circle_outline,
          run: (_) => setTrack(
            t.copyWith(
              pieces: [
                for (final (j, q) in t.pieces.indexed)
                  if (j != k) q,
              ],
            ),
          ),
        ),
      ]);
    }
    if (t.pieces.length < RoomTrack.maxPieces) {
      for (final (label, piece) in const [
        ('Add a straight', TrackPiece()),
        (
          'Add a curve right',
          TrackPiece(kind: TrackPieceKind.curve, angle: 90),
        ),
        (
          'Add a curve left',
          TrackPiece(kind: TrackPieceKind.curve, angle: -90),
        ),
        ('Add a jump', TrackPiece(kind: TrackPieceKind.jump)),
      ]) {
        rows.add(
          ActionRow(
            label,
            id: 'addTrackPiece:${t.id}:${piece.kind.name}${piece.angle}',
            icon: Icons.add,
            run: (_) => setTrack(t.copyWith(pieces: [...t.pieces, piece])),
          ),
        );
      }
    }
    rows.add(
      ActionRow(
        'Remove track',
        id: 'removeTrack:${t.id}',
        icon: Icons.delete_outline,
        run: (_) => change(
          d.copyWith(
            tracks: [
              for (final x in d.tracks)
                if (x.id != t.id) x,
            ],
          ),
        ),
      ),
    );
  }
  return rows;
}

/// How [t]'s pieces in the sky are made (room_kit sky_tracks.dart).
List<PageRow> _skyRows(RoomTrack t, void Function(TrackSky v) set) {
  final sky = t.sky;
  final own = trackSkyColourways[sky.look]!;
  PageRow colour(
    String label,
    String key,
    int? v,
    int shows,
    TrackSky Function(int?) to,
  ) => ColourRow(
    label,
    id: 'trackSky$key:${t.id}',
    value: v,
    palette: [
      for (final all in trackSkyColourways.values)
        for (final c in all)
          (
            c.label,
            switch (key) {
              'Deck' => c.deck,
              'Second' => c.second,
              _ => c.edge,
            },
          ),
    ],
    allowNone: true,
    noneLabel: 'The look\'s own',
    noneShows: shows,
    onPick: (c) => set(to(c)),
  );
  return [
    ChoiceRow('Sky track look', [
      for (final v in TrackSkyLook.values)
        Choice(
          v.label,
          selected: sky.look == v,
          swatch: trackSkyColourways[v]!.first.deck,
          // (In its own colours: another look's rarely suit it.)
          pick: () => set(
            sky.copyWith(
              look: v,
              deck: () => null,
              second: () => null,
              edge: () => null,
            ),
          ),
        ),
    ], id: 'trackSkyLook:${t.id}'),
    ChoiceRow('Colourway', [
      for (final c in own)
        Choice(
          c.label,
          selected:
              sky.deckColour == c.deck &&
              sky.secondColour == c.second &&
              sky.edgeColour == c.edge,
          swatch: c.deck,
          pick: () => set(
            sky.copyWith(
              deck: () => c.deck,
              second: () => c.second,
              edge: () => c.edge,
            ),
          ),
        ),
    ], id: 'trackSkyWay:${t.id}'),
    colour(
      'Deck colour',
      'Deck',
      sky.deck,
      own.first.deck,
      (c) => sky.copyWith(deck: () => c),
    ),
    colour(
      'Second colour',
      'Second',
      sky.second,
      own.first.second,
      (c) => sky.copyWith(second: () => c),
    ),
    colour(
      'Edge colour',
      'Edge',
      sky.edge,
      own.first.edge,
      (c) => sky.copyWith(edge: () => c),
    ),
    SwitchRow(
      'Lit edges',
      id: 'trackSkyLights:${t.id}',
      value: sky.lights,
      onChanged: (v) => set(sky.copyWith(lights: v)),
    ),
    ChoiceRow('Held up by', [
      for (final v in TrackSupport.values)
        Choice(
          v.label,
          selected: sky.support == v,
          pick: () => set(sky.copyWith(support: v)),
        ),
    ], id: 'trackSkySupport:${t.id}'),
    SwitchRow(
      'Clouds round it',
      id: 'trackSkyClouds:${t.id}',
      value: sky.clouds,
      onChanged: (v) => set(sky.copyWith(clouds: v)),
    ),
    // (Only where it starts in the air: else the ground piece before it
    // says where from.)
    if (t.pieces.isNotEmpty && t.pieceFloats(0))
      NumberRow(
        'Starts how high',
        id: 'trackSkyHeight:${t.id}',
        value: sky.height,
        min: TrackSky.minHeight,
        max: TrackSky.maxHeight,
        steps: (TrackSky.maxHeight - TrackSky.minHeight).round(),
        format: _metres,
        onChanged: (v) => set(sky.copyWith(height: v)),
      ),
    if (t.left == TrackSide.none || t.right == TrackSide.none)
      NoteRow(
        'Where a side has no barrier a car can drive off it. The export '
        'says where those open edges are and where to put it back.',
      ),
  ];
}

List<PageRow> _streetRows(RoomCtx ctx) {
  final d = ctx.d;
  final c = ctx.controller;
  void change(RoomDesign next) =>
      c.setKeeping(next, 'Something standing there would no longer fit');
  void setStreet(RoomStreet n) => change(
    d.copyWith(
      streets: [for (final x in d.streets) x.id == n.id ? n.fitted : x],
    ),
  );
  final rows = <PageRow>[
    HeadingRow('Streets'),
    if (d.streets.length < maxStreets)
      ActionRow(
        'Add a street',
        id: 'addStreet',
        icon: Icons.add_road,
        run: (_) {
          final z = d.depth ~/ 2;
          change(
            d.copyWith(
              streets: [
                ...d.streets,
                RoomStreet(
                  id: d.freeId('street'),
                  points: [(0, z), (d.width - 1, z)],
                ),
              ],
            ),
          );
        },
      ),
    if (d.streets.length < maxStreets)
      ActionRow(
        'Add a roundabout',
        id: 'addRoundabout',
        icon: Icons.roundabout_left,
        run: (_) => change(
          d.copyWith(
            streets: [
              ...d.streets,
              RoomStreet.roundabout(
                id: d.freeId('street'),
                x: d.width ~/ 2,
                z: d.depth ~/ 2,
                drive: d.streets.isEmpty
                    ? DriveSide.right
                    : d.streets.first.drive,
              ),
            ],
          ),
        ),
      ),
    NoteRow(
      d.streets.isEmpty
          ? 'A street is a road with kerbs and raised pavements either '
                'side, lying on the land. Streets that meet join with '
                'rounded corners and zebra crossings.'
          : 'Move each point; add points to turn corners. Run a street '
                'into another one for a T-junction or a crossroads.',
    ),
  ];
  for (final (i, s) in d.streets.indexed) {
    rows.addAll([
      HeadingRow(
        'Street ${i + 1} · ${s.style == StreetStyle.town ? 'Town' : 'Plain'}'
        ' · ${s.forward} + ${s.backward} lanes'
        '${s.median > 0 ? ', median' : ''} · ${_metres(s.width)} road',
      ),
      if (streetProblem(d, s) case final problem?) NoteRow(problem),
      ChoiceRow('Style', [
        for (final (v, name) in const [
          (StreetStyle.town, 'Town (blue-black asphalt, warm slabs)'),
          (StreetStyle.plain, 'Plain (grey asphalt, concrete)'),
        ])
          Choice(
            name,
            selected: s.style == v,
            pick: () => setStreet(s.copyWith(style: v)),
          ),
      ], id: 'streetStyle:${s.id}'),
      ChoiceRow('Centre line', [
        for (final v in StreetLine.values)
          Choice(
            v.label,
            selected: s.centre == v,
            pick: () => setStreet(s.copyWith(centre: v)),
          ),
      ], id: 'streetCentre:${s.id}'),
      SwitchRow(
        'Edge lines',
        id: 'streetEdges:${s.id}',
        value: s.edges,
        onChanged: (v) => setStreet(s.copyWith(edges: v)),
      ),
      SwitchRow(
        'Zebra crossings at junctions',
        id: 'streetCross:${s.id}',
        value: s.crossings,
        onChanged: (v) => setStreet(s.copyWith(crossings: v)),
      ),
      NumberRow(
        'Road width',
        id: 'streetW:${s.id}',
        value: s.width,
        min: RoomStreet.minWidth,
        max: RoomStreet.maxWidth,
        steps: ((RoomStreet.maxWidth - RoomStreet.minWidth) * 2).round(),
        format: _metres,
        onChanged: (v) => setStreet(s.copyWith(width: v)),
      ),
      NumberRow(
        'Pavement width',
        id: 'streetWalk:${s.id}',
        value: s.walk,
        min: 0,
        max: RoomStreet.maxWalk,
        steps: (RoomStreet.maxWalk * 4).round(),
        format: (v) => v == 0 ? 'none' : _metres(v),
        onChanged: (v) => setStreet(s.copyWith(walk: v)),
      ),
      NumberRow(
        'Kerb height',
        id: 'streetKerb:${s.id}',
        value: s.kerb,
        min: 0,
        max: RoomStreet.maxKerb,
        steps: (RoomStreet.maxKerb * 100).round(),
        format: (v) => v == 0 ? 'flush' : '${(v * 100).round()} cm',
        onChanged: (v) => setStreet(s.copyWith(kerb: v)),
      ),
      ChoiceRow('Guardrails', [
        for (final v in StreetRails.values)
          Choice(
            v.label,
            selected: s.rails == v,
            pick: () => setStreet(s.copyWith(rails: v)),
          ),
      ], id: 'streetRails:${s.id}'),
      ..._railGapRows(ctx, s, setStreet),
      ..._muralRows(ctx, s, setStreet),
      if (s.pieces.any((p) => p.tunnel)) ...[
        ChoiceRow('Tunnel mouths', [
          for (final v in TunnelMouth.values)
            Choice(
              v.label,
              selected: s.tunnel.mouth == v,
              pick: () => setStreet(
                s.copyWith(
                  tunnel: TunnelLook(mouth: v, light: s.tunnel.light),
                ),
              ),
            ),
        ], id: 'tunnelMouth:${s.id}'),
        ChoiceRow('Tunnel lamps', [
          for (final v in TunnelLight.values)
            Choice(
              v.label,
              selected: s.tunnel.light == v,
              pick: () => setStreet(
                s.copyWith(
                  tunnel: TunnelLook(mouth: s.tunnel.mouth, light: v),
                ),
              ),
            ),
        ], id: 'tunnelLight:${s.id}'),
      ],
      if (s.byPieces && s.pieces.any((p) => p.bridge && !p.tunnel))
        ..._viaductRows(d, s, setStreet),
      ..._lineRows(ctx, s),
      ...fenceRows(ctx, street: s.id),
      ...closureRows(ctx, s.id),
      ..._laneRows(s, setStreet),
      ChoiceRow('Laid', [
        Choice(
          'Through points',
          selected: !s.byPieces,
          pick: () {
            if (!s.byPieces) return;
            // (Its start and its end, as cells.)
            final net = streetNetOf(d);
            final k = net.streets.indexWhere((x) => x.id == s.id);
            final (ex, ez) = k < 0 ? (0.0, 0.0) : net.line(k).last;
            final end = (
              ((ex + d.widthM / 2) / RoomDesign.cell).floor().clamp(
                0,
                d.width - 1,
              ),
              ((ez + d.depthM / 2) / RoomDesign.cell).floor().clamp(
                0,
                d.depth - 1,
              ),
            );
            setStreet(s.copyWith(points: [s.points.first, end], pieces: []));
          },
        ),
        Choice(
          'In pieces (straights and curves)',
          selected: s.byPieces,
          pick: () {
            if (s.byPieces) return;
            // (One straight along its first stretch.)
            final (ax, az) = s.points.first;
            final (bx, bz) = s.points.length > 1 ? s.points[1] : (ax, az + 40);
            final dx = (bx - ax) * RoomDesign.cell;
            final dz = (bz - az) * RoomDesign.cell;
            setStreet(
              s.copyWith(
                points: [s.points.first],
                heading: (math.atan2(dx, dz) * 180 / math.pi).round(),
                pieces: [
                  RoadPiece(
                    length: math.max(
                      RoadPiece.minLength,
                      math.sqrt(dx * dx + dz * dz),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ], id: 'streetLaid:${s.id}'),
    ]);
    if (s.byPieces) {
      rows.addAll(_roadPieceRows(d, s, setStreet));
      rows.add(
        ActionRow(
          'Remove street',
          id: 'removeStreet:${s.id}',
          icon: Icons.delete_outline,
          run: (_) => change(
            d.copyWith(
              streets: [
                for (final x in d.streets)
                  if (x.id != s.id) x,
              ],
            ),
          ),
        ),
      );
      continue;
    }
    for (final (k, (px, pz)) in s.points.indexed) {
      List<(int, int)> moved((int, int) p) => [
        for (final (j, q) in s.points.indexed) j == k ? p : q,
      ];
      rows.addAll([
        NumberRow(
          'Point ${k + 1} across',
          id: 'streetX:${s.id}:$k',
          value: px.toDouble(),
          min: 0,
          max: (d.width - 1).toDouble(),
          steps: d.width - 1,
          format: (v) => _metres(v * RoomDesign.cell),
          onChanged: (v) =>
              setStreet(s.copyWith(points: moved((v.round(), pz)))),
        ),
        NumberRow(
          'Point ${k + 1} back to front',
          id: 'streetZ:${s.id}:$k',
          value: pz.toDouble(),
          min: 0,
          max: (d.depth - 1).toDouble(),
          steps: d.depth - 1,
          format: (v) => _metres(v * RoomDesign.cell),
          onChanged: (v) =>
              setStreet(s.copyWith(points: moved((px, v.round())))),
        ),
      ]);
    }
    if (s.points.length < RoomStreet.maxPoints) {
      rows.add(
        ActionRow(
          'Add a point',
          id: 'addStreetPoint:${s.id}',
          icon: Icons.add_location_alt_outlined,
          run: (_) {
            // (On past the last point, the way the street was going.)
            final (lx, lz) = s.points.last;
            final (bx, bz) = s.points[s.points.length - 2];
            final dx = (lx - bx).sign * 16, dz = (lz - bz).sign * 16;
            setStreet(
              s.copyWith(
                points: [
                  ...s.points,
                  (
                    (lx + dx).clamp(0, d.width - 1),
                    (lz + dz).clamp(0, d.depth - 1),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }
    if (s.points.length > 2) {
      rows.add(
        ActionRow(
          'Remove the last point',
          id: 'removeStreetPoint:${s.id}',
          icon: Icons.remove_circle_outline,
          run: (_) => setStreet(
            s.copyWith(points: s.points.sublist(0, s.points.length - 1)),
          ),
        ),
      );
    }
    rows.add(
      ActionRow(
        'Remove street',
        id: 'removeStreet:${s.id}',
        icon: Icons.delete_outline,
        run: (_) => change(
          d.copyWith(
            streets: [
              for (final x in d.streets)
                if (x.id != s.id) x,
            ],
          ),
        ),
      ),
    );
  }
  return rows;
}

/// How the street pages call street [s] of [d]: "street 2".
/// The things a street can be lined with in one go, and how far apart.
const _lineWith = [
  ('sfLampTall', 'street lamps', 24.0),
  ('sfLampPost', 'lantern posts', 16.0),
  ('sfUtilityPole', 'utility poles', 30.0),
  ('sfBollard', 'bollards', 4.0),
  ('sfHydrant', 'hydrants', 60.0),
];

/// How a street's bridges are built: plain, or a viaduct and its lamps.
List<PageRow> _viaductRows(
  RoomDesign d,
  RoomStreet s,
  void Function(RoomStreet s) set,
) {
  final look = s.viaduct;
  void to(ViaductLook v) => set(s.copyWith(viaduct: () => v));
  return [
    ChoiceRow('Its bridges', [
      Choice(
        'Plain bridge',
        selected: look == null,
        pick: () => set(s.copyWith(viaduct: () => null)),
      ),
      Choice(
        'Viaduct: round piers, solid barriers',
        selected: look != null,
        // (Its lamps on when the area's lights are.)
        pick: () => to(
          look ?? ViaductLook(lit: d.time?.lightsOn ?? outdoorNight(d) > 0),
        ),
      ),
    ], id: 'viaduct:${s.id}'),
    if (look != null) ...[
      SwitchRow(
        'Lamps in its barriers',
        id: 'viaductBarrierLamps:${s.id}',
        value: look.barrierLamps,
        onChanged: (v) => to(look.copyWith(barrierLamps: v)),
      ),
      SwitchRow(
        'Lamps under its deck',
        id: 'viaductUnderLamps:${s.id}',
        value: look.underLamps,
        onChanged: (v) => to(look.copyWith(underLamps: v)),
      ),
      if (look.lamps) ...[
        ChoiceRow('Viaduct lamps', [
          for (final v in TunnelLight.values)
            Choice(
              v.label,
              selected: look.light == v,
              pick: () => to(look.copyWith(light: v)),
            ),
        ], id: 'viaductLight:${s.id}'),
        SwitchRow(
          'Viaduct lamps on',
          id: 'viaductLit:${s.id}',
          value: look.lit,
          onChanged: (v) => to(look.copyWith(lit: v)),
        ),
      ],
    ],
  ];
}

/// A street's "Line it with…" actions: lamps, poles, bollards set along
/// its sides as ordinary objects (lamps lit at night).
List<PageRow> _lineRows(RoomCtx ctx, RoomStreet s) {
  final c = ctx.controller;
  return [
    for (final (type, name, gap) in _lineWith)
      ActionRow(
        'Line it with $name',
        id: 'streetLine:${s.id}:$type',
        icon: Icons.more_horiz,
        run: (_) {
          final (next, n) = lineStreet(ctx.d, s.id, type, gap: gap);
          n > 0 ? c.set(next) : c.refuse('There is no room for $name along it');
        },
      ),
  ];
}

/// Street [s]'s gaps, where its edge is open: no guardrail there and no
/// parapet on a bridge. Each one's start, length and side.
List<PageRow> _railGapRows(
  RoomCtx ctx,
  RoomStreet s,
  void Function(RoomStreet s) setStreet,
) {
  final net = streetNetOf(ctx.d);
  final i = net.streets.indexWhere((o) => o.id == s.id);
  if (i < 0) return const [];
  final gaps = s.railGaps;
  if (gaps.isEmpty && s.rails == StreetRails.none && net.bridges(i).isEmpty) {
    return const [];
  }
  final long = net.length(i);
  void put(int k, RailGap? g) => setStreet(
    s.copyWith(
      railGaps: [
        for (final (j, o) in gaps.indexed)
          if (j != k) o else ?g,
        if (k >= gaps.length) ?g,
      ],
    ),
  );
  String metres(double v) => '${v.round()} m';
  return [
    if (gaps.length < RoomStreet.maxRailGaps)
      ActionRow(
        'Add a gap in its rails',
        icon: Icons.space_bar,
        run: (_) {
          final from = (long / 2 - 5).clamp(0.0, long).roundToDouble();
          put(gaps.length, RailGap(from, from + 10));
        },
        id: 'railGapAdd:${s.id}',
      ),
    for (final (k, g) in gaps.indexed) ...[
      NumberRow(
        'Gap ${k + 1} starts',
        id: 'railGapFrom:${s.id}:$k',
        value: g.from.clamp(0, long),
        min: 0,
        max: long,
        steps: math.max(1, long.round()),
        format: metres,
        onChanged: (v) => put(
          k,
          RailGap(
            v.roundToDouble(),
            v.roundToDouble() + (g.to - g.from),
            g.side,
          ),
        ),
      ),
      NumberRow(
        'Gap ${k + 1} is long',
        id: 'railGapLong:${s.id}:$k',
        value: (g.to - g.from).clamp(2, 60),
        min: 2,
        max: 60,
        steps: 58,
        format: metres,
        onChanged: (v) =>
            put(k, RailGap(g.from, g.from + v.roundToDouble(), g.side)),
      ),
      ChoiceRow('Gap ${k + 1} is on', [
        for (final v in StreetRails.values)
          if (v != StreetRails.none)
            Choice(
              v.label,
              selected: g.side == v,
              pick: () => put(k, RailGap(g.from, g.to, v)),
            ),
      ], id: 'railGapSide:${s.id}:$k'),
      ActionRow(
        'Close gap ${k + 1}',
        icon: Icons.delete_outline,
        run: (_) => put(k, null),
        id: 'railGapClose:${s.id}:$k',
      ),
    ],
  ];
}

/// The murals on street [s]'s mountain walls: add one, then each one's
/// place, size, picture, colours and coat.
List<PageRow> _muralRows(
  RoomCtx ctx,
  RoomStreet s,
  void Function(RoomStreet s) setStreet,
) {
  final net = streetNetOf(ctx.d);
  final i = net.streets.indexWhere((o) => o.id == s.id);
  if (i < 0) return const [];
  final walls = [
    for (final r in hillLandOf(ctx.d)?.runs ?? const <HillRun>[])
      if (r.street == i && r.face == HillFace.wall) r,
  ];
  final all = s.murals;
  if (all.isEmpty && walls.isEmpty) return const [];
  final long = net.length(i);
  void put(int k, RoadMural? m) => setStreet(
    s.copyWith(
      murals: [
        for (final (j, o) in all.indexed)
          if (j != k) o else ?m?.fitted,
        if (k >= all.length) ?m?.fitted,
      ],
    ),
  );
  // (On the longest wall, in the middle of what is still bare of it.)
  RoadMural? fresh() {
    (double, double, bool)? best;
    for (final r in walls) {
      final cuts = [
        r.points.first.s,
        for (final m in [...all]..sort((a, b) => a.from.compareTo(b.from)))
          if (m.right == r.right) ...[m.from, m.to],
        r.points.last.s,
      ];
      for (var k = 0; k + 1 < cuts.length; k += 2) {
        final a = math.max(cuts[k], r.points.first.s);
        final b = math.min(cuts[k + 1], r.points.last.s);
        if (best == null || b - a > best.$2 - best.$1) best = (a, b, r.right);
      }
    }
    if (best == null || best.$2 - best.$1 < RoadMural.minLong + 1) return null;
    final size = math.min(12.0, (best.$2 - best.$1 - 1).floorToDouble());
    final from = ((best.$1 + best.$2 - size) / 2).roundToDouble();
    return RoadMural(
      from,
      from + size,
      right: best.$3,
      art: MuralArt.values[all.length % MuralArt.values.length],
    );
  }

  return [
    if (all.length < RoomStreet.maxMurals)
      ActionRow(
        'Paint a mural on its wall',
        icon: Icons.brush_outlined,
        run: (_) {
          final m = fresh();
          m == null
              ? ctx.controller.refuse('There is no bare wall left on it')
              : put(all.length, m);
        },
        id: 'muralAdd:${s.id}',
      ),
    for (final (k, m) in all.indexed) ...[
      ChoiceRow('Mural ${k + 1}', [
        for (final v in MuralArt.values)
          Choice(
            v.label,
            selected: m.art == v,
            pick: () => put(k, m.copyWith(art: v)),
          ),
      ], id: 'muralArt:${s.id}:$k'),
      ChoiceRow('Its colours', [
        for (final v in MuralColours.values)
          Choice(
            v.label,
            selected: m.colours == v,
            pick: () => put(k, m.copyWith(colours: v)),
          ),
      ], id: 'muralColours:${s.id}:$k'),
      ColourRow(
        'Its coat behind',
        id: 'muralBack:${s.id}:$k',
        value: m.back,
        palette: roadWallPaints,
        allowNone: true,
        noneLabel: 'The wall',
        noneShows: 0xFFC8C2B4,
        onPick: (c) => put(k, m.copyWith(back: () => c)),
      ),
      NumberRow(
        'It starts',
        id: 'muralFrom:${s.id}:$k',
        value: m.from.clamp(0, long),
        min: 0,
        max: long,
        steps: math.max(1, long.round()),
        format: (v) => '${v.round()} m',
        onChanged: (v) => put(
          k,
          m.copyWith(from: v.roundToDouble(), to: v.roundToDouble() + m.long),
        ),
      ),
      NumberRow(
        'It is long',
        id: 'muralLong:${s.id}:$k',
        value: m.long,
        min: RoadMural.minLong,
        max: RoadMural.maxLong,
        steps: (RoadMural.maxLong - RoadMural.minLong).round(),
        format: (v) => '${v.round()} m',
        onChanged: (v) => put(k, m.copyWith(to: m.from + v.roundToDouble())),
      ),
      NumberRow(
        'It is high',
        id: 'muralHigh:${s.id}:$k',
        value: m.high,
        min: RoadMural.minHigh,
        max: RoadMural.maxHigh,
        steps: ((RoadMural.maxHigh - RoadMural.minHigh) * 2).round(),
        format: _metres,
        onChanged: (v) => put(k, m.copyWith(high: v)),
      ),
      NumberRow(
        'It is off the road',
        id: 'muralUp:${s.id}:$k',
        value: m.up,
        min: 0,
        max: RoadMural.maxUp,
        steps: (RoadMural.maxUp * 5).round(),
        format: _metres,
        onChanged: (v) => put(k, m.copyWith(up: v)),
      ),
      ChoiceRow('It is on the', [
        for (final v in const [true, false])
          Choice(
            v ? 'Right' : 'Left',
            selected: m.right == v,
            pick: () => put(k, m.copyWith(right: v)),
          ),
      ], id: 'muralSide:${s.id}:$k'),
      ActionRow(
        'Paint over mural ${k + 1}',
        icon: Icons.delete_outline,
        run: (_) => put(k, null),
        id: 'muralClose:${s.id}:$k',
      ),
    ],
  ];
}

/// The fence along a street ([street]) or round a building's lot
/// ([building]): its kind (or none), then, with one, the sides it lines
/// or its yard and gate, and its colourway. Fences that break
/// (room_kit's fences.dart): every panel exports in every state.
List<PageRow> fenceRows(RoomCtx ctx, {String? street, String? building}) {
  final d = ctx.d;
  final key = street ?? building!;
  final i = d.fenceRuns.indexWhere(
    (f) => street != null ? f.street == street : f.building == building,
  );
  final f = i < 0 ? null : d.fenceRuns[i];
  void put(RoomFence? n) {
    final runs = [...d.fenceRuns];
    if (n == null) {
      if (i >= 0) runs.removeAt(i);
    } else if (i >= 0) {
      runs[i] = n;
    } else {
      if (runs.length >= maxFenceRuns) {
        ctx.controller.refuse('The area has all the fences it can');
        return;
      }
      runs.add(n);
    }
    ctx.controller.set(d.copyWith(fenceRuns: runs));
  }

  final type = f == null ? null : roomObjectType(f.kind.object);
  return [
    ChoiceRow(street != null ? 'Fence along it' : 'Fence round its lot', [
      Choice('None', selected: f == null, pick: () => put(null)),
      for (final k in FenceKind.values)
        Choice(
          k.label,
          selected: f?.kind == k,
          pick: () => put(
            f?.copyWith(kind: k, colourway: () => null) ??
                RoomFence(
                  id: d.freeId('fence'),
                  kind: k,
                  street: street,
                  building: building,
                ),
          ),
        ),
    ], id: 'fence:$key'),
    if (f != null && street != null)
      ChoiceRow('Fence on', [
        for (final v in FenceSides.values)
          Choice(
            v.label,
            selected: f.sides == v,
            pick: () => put(f.copyWith(sides: v)),
          ),
      ], id: 'fenceSides:$key'),
    if (f != null && building != null) ...[
      NumberRow(
        'Fence out from its walls',
        id: 'fenceYard:$key',
        value: f.yard,
        min: 0.5,
        max: RoomFence.maxYard,
        steps: ((RoomFence.maxYard - 0.5) * 2).round(),
        format: (v) => '${(v * 10).round() / 10}m',
        onChanged: (v) => put(f.copyWith(yard: v)),
      ),
      SwitchRow(
        f.kind.gateObject != null
            ? 'A gate at its front'
            : 'A way in at its front',
        id: 'fenceGate:$key',
        value: f.gate,
        onChanged: (v) => put(f.copyWith(gate: v)),
      ),
    ],
    if (f != null && type != null)
      ChoiceRow('Fence colours', [
        Choice(
          'As made',
          selected: f.colourway == null,
          pick: () => put(f.copyWith(colourway: () => null)),
        ),
        for (final w in colourwaysOf(type))
          Choice(
            w.label,
            selected: f.colourway == w.id,
            pick: () => put(f.copyWith(colourway: () => w.id)),
          ),
      ], id: 'fenceColours:$key'),
  ];
}

/// A street closed off ([street]): by what (or not), where along it, a
/// chain-link one's gate, and its colours. Closed roads (room_kit's
/// closures.dart): every piece across it exports in every state, whole
/// and as chunks.
List<PageRow> closureRows(RoomCtx ctx, String street) {
  final d = ctx.d;
  final i = d.closures.indexWhere((c) => c.street == street);
  final c = i < 0 ? null : d.closures[i];
  void put(RoomClosure? n) {
    final all = [...d.closures];
    if (n == null) {
      if (i >= 0) all.removeAt(i);
    } else if (i >= 0) {
      all[i] = n;
    } else {
      if (all.length >= maxClosures) {
        ctx.controller.refuse('The area has all the closed roads it can');
        return;
      }
      all.add(n);
    }
    ctx.controller.set(d.copyWith(closures: all));
  }

  // (Its colours: those of the main piece across it.)
  final type = c == null
      ? null
      : roomObjectType(switch (c.kind) {
          ClosureKind.roadworks => 'cbBarrier',
          ClosureKind.hoarding => 'cbHoarding',
          ClosureKind.chainLink => 'fcChain',
          ClosureKind.crates => 'cbCrates',
        });
  return [
    ChoiceRow('Closed off', [
      Choice('No', selected: c == null, pick: () => put(null)),
      for (final k in ClosureKind.values)
        Choice(
          k.label,
          selected: c?.kind == k,
          pick: () => put(
            c?.copyWith(kind: k, colourway: () => null) ??
                RoomClosure(id: d.freeId('closed'), street: street, kind: k),
          ),
        ),
    ], id: 'closure:$street'),
    if (c != null) ...[
      NumberRow(
        'Closed where along it',
        id: 'closureAt:$street',
        value: c.at,
        min: 0,
        max: 1,
        steps: 20,
        format: (v) => '${(v * 100).round()}%',
        onChanged: (v) => put(c.copyWith(at: v)),
      ),
      if (c.kind == ClosureKind.chainLink)
        SwitchRow(
          'A gate in it',
          id: 'closureGate:$street',
          value: c.gate,
          onChanged: (v) => put(c.copyWith(gate: v)),
        ),
      if (type != null)
        ChoiceRow('Closure colours', [
          Choice(
            'As made',
            selected: c.colourway == null,
            pick: () => put(c.copyWith(colourway: () => null)),
          ),
          for (final w in colourwaysOf(type))
            Choice(
              w.label,
              selected: c.colourway == w.id,
              pick: () => put(c.copyWith(colourway: () => w.id)),
            ),
        ], id: 'closureColours:$street'),
    ],
  ];
}

String _streetName(RoomDesign d, RoomStreet s) =>
    'street ${d.streets.indexWhere((o) => o.id == s.id) + 1}';

/// A street's lanes: a road type in one go, the lanes each way, their
/// width, the median, the side traffic keeps to and the speed class.
List<PageRow> _laneRows(RoomStreet s, void Function(RoomStreet) set) {
  String lanes(double v) => '${v.round()}';
  return [
    ChoiceRow('Road type', [
      for (final (name, f, b, lane, median) in const [
        ('Two-lane street', 1, 1, 3.0, 0.0),
        ('One-way street', 1, 0, 3.5, 0.0),
        ('Four-lane road', 2, 2, 3.25, 0.0),
        ('Six-lane road', 3, 3, 3.25, 0.0),
        ('Divided highway, 4 lanes', 2, 2, 3.5, 3.0),
        ('Divided highway, 6 lanes', 3, 3, 3.5, 3.0),
        ('Divided highway, 8 lanes', 4, 4, 3.5, 4.0),
      ])
        Choice(
          name,
          selected:
              s.forward == f &&
              s.backward == b &&
              (s.median > 0) == (median > 0) &&
              (s.laneWidth - lane).abs() < 0.01,
          pick: () {
            final next = s.withLanes(
              forward: f,
              backward: b,
              lane: lane,
              median: median,
            );
            set(median > 0 ? next.copyWith(edges: true) : next);
          },
        ),
    ], id: 'streetType:${s.id}'),
    NumberRow(
      'Lanes the way it runs',
      id: 'streetFwd:${s.id}',
      value: s.forward.toDouble(),
      min: 0,
      max: RoomStreet.maxLanes.toDouble(),
      steps: RoomStreet.maxLanes,
      format: lanes,
      onChanged: (v) => set(s.withLanes(forward: v.round())),
    ),
    NumberRow(
      'Lanes the other way',
      id: 'streetBack:${s.id}',
      value: s.backward.toDouble(),
      min: 0,
      max: RoomStreet.maxLanes.toDouble(),
      steps: RoomStreet.maxLanes,
      format: (v) => v < 0.5 ? 'none (one-way)' : lanes(v),
      onChanged: (v) => set(s.withLanes(backward: v.round())),
    ),
    NumberRow(
      'Lane width',
      id: 'streetLane:${s.id}',
      value: s.laneWidth,
      min: RoomStreet.minLane,
      max: RoomStreet.maxLane,
      steps: ((RoomStreet.maxLane - RoomStreet.minLane) * 4).round(),
      format: _metres,
      onChanged: (v) => set(s.withLanes(lane: v)),
    ),
    NumberRow(
      'Median',
      id: 'streetMedian:${s.id}',
      value: s.median,
      min: 0,
      max: RoomStreet.maxMedian,
      steps: (RoomStreet.maxMedian * 2).round(),
      format: (v) => v == 0 ? 'none' : _metres(v),
      onChanged: (v) => set(s.withLanes(median: v)),
    ),
    ChoiceRow('Traffic keeps to the', [
      for (final v in DriveSide.values)
        Choice(
          v.label,
          selected: s.drive == v,
          pick: () => set(s.copyWith(drive: v)),
        ),
    ], id: 'streetDrive:${s.id}'),
    ChoiceRow('Speed class', [
      Choice(
        'From its lanes (${s.copyWith(speed: () => null).speedClass.label})',
        selected: s.speed == null,
        pick: () => set(s.copyWith(speed: () => null)),
      ),
      for (final v in RoadSpeed.values)
        Choice(
          '${v.label} (${v.kmh} km/h)',
          selected: s.speed == v,
          pick: () => set(s.copyWith(speed: () => v)),
        ),
    ], id: 'streetSpeed:${s.id}'),
  ];
}

/// A street laid in pieces: its start and heading, each piece (a
/// straight's length, a curve's turn and radius, the lanes and median at
/// its end), added and removed.
List<PageRow> _roadPieceRows(
  RoomDesign d,
  RoomStreet s,
  void Function(RoomStreet) set,
) {
  String deg(double v) => '${v.round()}°';
  void setPiece(int k, RoadPiece p) => set(
    s.copyWith(
      pieces: [for (final (j, q) in s.pieces.indexed) j == k ? p.fitted : q],
    ),
  );
  final (px, pz) = s.points.first;
  final slip = s.slip, fork = s.fork;
  // (Streets a slip road may join: the others, not slip roads themselves.)
  final hosts = [
    for (final o in d.streets)
      if (o.id != s.id && !(o.byPieces && o.slip != null)) o,
  ];
  final net = streetNetOf(d);
  final host = slip == null
      ? -1
      : net.streets.indexWhere((o) => o.id == slip.street);
  final forkHost = fork == null
      ? -1
      : net.streets.indexWhere((o) => o.id == fork.street);
  // (Off a curve it runs beside the road at first, unless told how far.)
  RoadSlip fit(RoadSlip v) {
    final t = net.streets.indexWhere((o) => o.id == v.street);
    if (t < 0 || v.beside > 0 || net.length(t) <= 0) return v;
    final at = v.at.clamp(0.0, net.length(t));
    final (_, _, ax, az) = net.frameAt(t, math.max(0, at - 14));
    final (_, _, bx, bz) = net.frameAt(t, math.min(net.length(t), at + 14));
    return ax * bx + az * bz > 0.9995 ? v : v.copyWith(beside: 20);
  }

  final rows = <PageRow>[
    ChoiceRow('Starts', [
      Choice(
        'From its own start',
        selected: slip == null && fork == null,
        pick: () => set(s.copyWith(slip: () => null, fork: () => null).fitted),
      ),
      for (final o in hosts)
        for (final kind in SlipKind.values)
          Choice(
            '${kind == SlipKind.off ? 'Off-ramp of' : 'On-ramp to'} '
            '${_streetName(d, o)}',
            selected: slip?.street == o.id && slip?.kind == kind,
            pick: () => set(
              s
                  .copyWith(
                    fork: () => null,
                    slip: () => fit(
                      (slip ?? RoadSlip(street: o.id)).copyWith(
                        street: o.id,
                        kind: kind,
                      ),
                    ),
                  )
                  .fitted,
            ),
          ),
      for (final o in hosts)
        for (final kind in ForkKind.values)
          Choice(
            '${kind == ForkKind.split ? 'Fork: splits off' : 'Fork: runs into'} '
            '${_streetName(d, o)}',
            selected: fork?.street == o.id && fork?.kind == kind,
            pick: () => set(
              s
                  .copyWith(
                    slip: () => null,
                    fork: () => (fork ?? RoadFork(street: o.id)).copyWith(
                      street: o.id,
                      kind: kind,
                    ),
                  )
                  .fitted,
            ),
          ),
    ], id: 'streetSlip:${s.id}'),
    if (fork != null) ...[
      NoteRow(
        fork.kind == ForkKind.split
            ? 'It starts in that road, edge on edge and the same way; its '
                  'first piece curves it away. Give it the same lanes, and '
                  'curve that road the other way there for a Y both sides '
                  'take at speed.'
            : 'Laid back from where the two are one road: its first piece '
                  'curves it away from there, and traffic on it drives '
                  'towards that road.',
      ),
      ChoiceRow('Parts to the', [
        for (final right in const [true, false])
          Choice(
            right ? 'Right of the way that road is laid' : 'Left',
            selected: fork.right == right,
            pick: () =>
                set(s.copyWith(fork: () => fork.copyWith(right: right))),
          ),
      ], id: 'streetForkSide:${s.id}'),
      if (forkHost >= 0)
        NumberRow(
          'Where along it',
          id: 'streetForkAt:${s.id}',
          value: fork.at.clamp(0.0, net.length(forkHost)),
          min: 0,
          max: math.max(1, net.length(forkHost)),
          steps: math.max(1, net.length(forkHost).round()),
          format: _metres,
          onChanged: (v) => set(s.copyWith(fork: () => fork.copyWith(at: v))),
        ),
    ],
    if (slip != null) ...[
      NoteRow(
        slip.kind == SlipKind.off
            ? 'An off-ramp starts beside that road\'s outermost lane and '
                  'runs the way its traffic goes, widening out of it over '
                  'its first ${_metres(StreetNet.slipTaper)}; lay its pieces '
                  'away from there.'
            : 'An on-ramp is laid back from where it joins that road\'s '
                  'outermost lane (its traffic drives the other way, '
                  'towards that road, and merges in over its last '
                  '${_metres(StreetNet.slipTaper)}).',
      ),
      ChoiceRow('Side', [
        Choice(
          'Right of the way it is laid',
          selected: slip.right,
          pick: () => set(s.copyWith(slip: () => slip.copyWith(right: true))),
        ),
        Choice(
          'Left',
          selected: !slip.right,
          pick: () => set(s.copyWith(slip: () => slip.copyWith(right: false))),
        ),
      ], id: 'streetSlipSide:${s.id}'),
      if (host >= 0)
        NumberRow(
          'Where along it',
          id: 'streetSlipAt:${s.id}',
          value: slip.at.clamp(0.0, net.length(host)),
          min: 0,
          max: math.max(1, net.length(host)),
          steps: math.max(1, net.length(host).round()),
          format: _metres,
          onChanged: (v) =>
              set(s.copyWith(slip: () => fit(slip.copyWith(at: v)))),
        ),
      NumberRow(
        'Runs beside that road first',
        id: 'streetSlipBeside:${s.id}',
        value: slip.beside,
        min: 0,
        max: RoadSlip.maxBeside,
        steps: 40,
        format: (v) => v < 1 ? 'no' : _metres(v),
        onChanged: (v) =>
            set(s.copyWith(slip: () => slip.copyWith(beside: v < 1 ? 0 : v))),
      ),
    ],
    if (slip == null && fork == null) ...[
      NumberRow(
        'Start across',
        id: 'streetX:${s.id}:0',
        value: px.toDouble(),
        min: 0,
        max: (d.width - 1).toDouble(),
        steps: d.width - 1,
        format: (v) => _metres(v * RoomDesign.cell),
        onChanged: (v) => set(s.copyWith(points: [(v.round(), pz)])),
      ),
      NumberRow(
        'Start back to front',
        id: 'streetZ:${s.id}:0',
        value: pz.toDouble(),
        min: 0,
        max: (d.depth - 1).toDouble(),
        steps: d.depth - 1,
        format: (v) => _metres(v * RoomDesign.cell),
        onChanged: (v) => set(s.copyWith(points: [(px, v.round())])),
      ),
      NumberRow(
        'Start heading',
        id: 'streetHeading:${s.id}',
        value: s.heading.toDouble(),
        min: 0,
        max: 345,
        steps: 23,
        format: deg,
        onChanged: (v) => set(s.copyWith(heading: v.round())),
      ),
    ],
  ];
  for (final (k, p) in s.pieces.indexed) {
    final most = RoadPiece.maxRiseFor(p.lengthM);
    final curve = p.kind == RoadPieceKind.curve;
    rows.addAll([
      HeadingRow(
        'Piece ${k + 1} · ${p.kind.label}'
        '${curve ? ' ${p.angle > 0 ? 'right' : 'left'} ${deg(p.angle.abs())}' : ''}'
        ' · ${_metres(p.lengthM)}${p.changes ? ' · lanes change' : ''}'
        '${p.rise != 0 ? ' · ${p.rise > 0 ? 'climbs' : 'falls'} ${_metres(p.rise.abs())}' : ''}'
        '${p.bank > 0 ? ' · banked ${deg(p.bank)}' : ''}'
        '${p.bridge ? ' · bridge' : ''}'
        '${p.tunnel ? ' · tunnel' : ''}'
        '${p.hill != null ? ' · mountain road' : ''}'
        '${p.crest != null ? ' · ${p.crest!.kind.label.toLowerCase()}' : ''}',
      ),
      ChoiceRow('Kind', [
        for (final v in RoadPieceKind.values)
          Choice(
            v.label,
            selected: p.kind == v,
            pick: () => setPiece(k, p.copyWith(kind: v)),
          ),
      ], id: 'roadKind:${s.id}:$k'),
      if (curve) ...[
        NumberRow(
          'Turn (left − / right +)',
          id: 'roadAngle:${s.id}:$k',
          value: p.angle,
          min: -RoadPiece.maxAngle,
          max: RoadPiece.maxAngle,
          steps: 24,
          format: deg,
          onChanged: (v) => setPiece(k, p.copyWith(angle: v)),
        ),
        NumberRow(
          'Radius',
          id: 'roadRadius:${s.id}:$k',
          value: p.radius,
          min: RoadPiece.minRadius,
          max: RoadPiece.maxRadius,
          steps: 297,
          format: _metres,
          onChanged: (v) => setPiece(k, p.copyWith(radius: v)),
        ),
        NumberRow(
          'Bank (leans into its turn)',
          id: 'roadBank:${s.id}:$k',
          value: p.bank,
          min: 0,
          max: RoadPiece.maxBank,
          steps: 24,
          format: (v) => v < 0.25 ? 'level' : '${v.toStringAsFixed(1)}°',
          onChanged: (v) => setPiece(k, p.copyWith(bank: v < 0.25 ? 0 : v)),
        ),
        if (p.bank > 0)
          NumberRow(
            'Bank eases in and out over',
            id: 'roadBankEase:${s.id}:$k',
            value: p.bankEase,
            min: RoadPiece.minBankEase,
            max: RoadPiece.maxBankEase,
            steps: 35,
            format: _metres,
            onChanged: (v) => setPiece(k, p.copyWith(bankEase: v)),
          ),
      ] else
        NumberRow(
          'Length',
          id: 'roadLen:${s.id}:$k',
          value: p.length,
          min: RoadPiece.minLength,
          max: RoadPiece.maxLength,
          steps: 49,
          format: _metres,
          onChanged: (v) => setPiece(k, p.copyWith(length: v)),
        ),
      for (final (label, key, value) in [
        ('Lanes the way it runs, by its end', 'f', p.forward),
        ('Lanes the other way, by its end', 'b', p.backward),
      ])
        NumberRow(
          label,
          id: 'roadLanes$key:${s.id}:$k',
          value: (value ?? -1).toDouble(),
          min: -1,
          max: RoomStreet.maxLanes.toDouble(),
          steps: RoomStreet.maxLanes + 1,
          format: (v) => v < 0 ? 'as before' : '${v.round()}',
          onChanged: (v) {
            final n = v < 0 ? null : v.round();
            setPiece(
              k,
              key == 'f'
                  ? p.copyWith(forward: () => n)
                  : p.copyWith(backward: () => n),
            );
          },
        ),
      NumberRow(
        'Climb (falls below 0)',
        id: 'roadRise:${s.id}:$k',
        value: p.rise.clamp(-most, most),
        min: -most,
        max: most,
        steps: math.max(2, (most * 20).round()),
        format: (v) => v.abs() < 0.05
            ? 'level'
            : '${v > 0 ? 'up' : 'down'} ${v.abs().toStringAsFixed(1)} m',
        onChanged: (v) => setPiece(k, p.copyWith(rise: v.abs() < 0.05 ? 0 : v)),
      ),
      ChoiceRow('Under it', [
        Choice(
          'The land (built up or cut away)',
          selected: !p.bridge && !p.tunnel && p.hill == null,
          pick: () => setPiece(
            k,
            p.copyWith(bridge: false, tunnel: false, hill: () => null),
          ),
        ),
        Choice(
          'A mountain road: cut into the hill, a drop below',
          selected: p.hill != null,
          pick: () => setPiece(
            k,
            p.copyWith(
              bridge: false,
              tunnel: false,
              // (As the piece before it, if that is one.)
              hill: () =>
                  p.hill ??
                  (k > 0 ? s.pieces[k - 1].hill : null) ??
                  const RoadHill(),
            ),
          ),
        ),
        Choice(
          'A bridge: a deck on piers',
          selected: p.bridge,
          pick: () => setPiece(k, p.copyWith(bridge: true, tunnel: false)),
        ),
        Choice(
          'In a tunnel: the land closed over it',
          selected: p.tunnel,
          pick: () => setPiece(k, p.copyWith(bridge: false, tunnel: true)),
        ),
      ], id: 'roadBridge:${s.id}:$k'),
      if (!p.tunnel && p.lengthM >= RoadCrest.minLength) ...[
        ChoiceRow('Hump', [
          Choice(
            'None',
            selected: p.crest == null,
            pick: () => setPiece(k, p.copyWith(crest: () => null)),
          ),
          for (final (label, c) in const [
            ('A crest: cars go light over it', RoadCrest()),
            ('A jump, the way it is laid', RoadCrest.jump()),
            ('A jump, the way back', RoadCrest.jump(back: true)),
          ])
            if (!curve || c.kind == CrestKind.crest)
              Choice(
                label,
                selected: p.crest?.kind == c.kind && p.crest?.back == c.back,
                pick: () => setPiece(k, p.copyWith(crest: () => c)),
              ),
        ], id: 'roadCrest:${s.id}:$k'),
        if (p.crest case final c?)
          NumberRow(
            'How high',
            id: 'crestHigh:${s.id}:$k',
            value: c.height,
            min: RoadCrest.minHeight,
            max: math.max(
              RoadCrest.minHeight + 0.1,
              RoadCrest.maxHeightFor(c.kind, p.lengthM),
            ),
            steps: 28,
            format: _metres,
            onChanged: (v) =>
                setPiece(k, p.copyWith(crest: () => c.copyWith(height: v))),
          ),
      ],
      if (p.hill case final h?)
        ..._hillRows(
          '${s.id}:$k',
          h,
          (v) => setPiece(k, p.copyWith(hill: () => v)),
        ),
      NumberRow(
        'Median by its end',
        id: 'roadMedian:${s.id}:$k',
        value: p.median ?? -0.5,
        min: -0.5,
        max: RoomStreet.maxMedian,
        steps: (RoomStreet.maxMedian * 2).round() + 1,
        format: (v) => v < 0 ? 'as before' : (v == 0 ? 'none' : _metres(v)),
        onChanged: (v) =>
            setPiece(k, p.copyWith(median: () => v < 0 ? null : v)),
      ),
      if (s.pieces.length > 1)
        ActionRow(
          'Remove this piece',
          id: 'removeRoadPiece:${s.id}:$k',
          icon: Icons.remove_circle_outline,
          run: (_) => set(
            s.copyWith(
              pieces: [
                for (final (j, q) in s.pieces.indexed)
                  if (j != k) q,
              ],
            ),
          ),
        ),
    ]);
  }
  if (s.pieces.length < RoomStreet.maxPieces) {
    for (final (label, piece) in const [
      ('Add a straight', RoadPiece()),
      ('Add a curve right', RoadPiece(kind: RoadPieceKind.curve, angle: 45)),
      ('Add a curve left', RoadPiece(kind: RoadPieceKind.curve, angle: -45)),
    ]) {
      rows.add(
        ActionRow(
          label,
          id: 'addRoadPiece:${s.id}:${piece.kind.name}${piece.angle}',
          icon: Icons.add,
          run: (_) => set(s.copyWith(pieces: [...s.pieces, piece])),
        ),
      );
    }
  }
  return rows;
}

/// A mountain road piece's choices (room_kit's road_hill.dart).
List<PageRow> _hillRows(String id, RoadHill h, void Function(RoadHill) set) {
  final ways = colourwaysOf(roomObjectType('ntfRockFace')!);
  String deg(double v) => '${v.round()}°';
  return [
    ChoiceRow('Where the hill is higher', [
      for (final v in HillFace.values)
        Choice(
          v.label,
          selected: h.up == v,
          pick: () => set(h.copyWith(up: v)),
        ),
    ], id: 'hillUp:$id'),
    ChoiceRow('Where it drops away', [
      for (final v in HillFace.values)
        Choice(
          v == HillFace.earth ? 'Open slope' : v.label,
          selected: h.down == v,
          pick: () => set(h.copyWith(down: v)),
        ),
    ], id: 'hillDown:$id'),
    if (h.down == HillFace.earth || h.side != HillSide.land)
      NumberRow(
        'Slope of the drop',
        id: 'hillSlope:$id',
        value: h.slope,
        min: RoadHill.minSlope,
        max: RoadHill.maxSlope,
        steps: 35,
        format: deg,
        onChanged: (v) => set(h.copyWith(slope: v)),
      ),
    SwitchRow(
      'Guardrail along the drop',
      id: 'hillRail:$id',
      value: h.rail,
      onChanged: (v) => set(h.copyWith(rail: v)),
    ),
    ChoiceRow('Raise a hill beside it', [
      for (final v in HillSide.values)
        Choice(
          v == HillSide.land ? 'No: as the land lies' : v.label,
          selected: h.side == v,
          pick: () => set(h.copyWith(side: v)),
        ),
    ], id: 'hillSide:$id'),
    if (h.side != HillSide.land)
      NumberRow(
        'How high over the road',
        id: 'hillHigh:$id',
        value: h.high,
        min: RoadHill.minHigh,
        max: RoadHill.maxHigh,
        steps: 56,
        format: _metres,
        onChanged: (v) => set(h.copyWith(high: v)),
      ),
    if (h.up == HillFace.wall || h.down == HillFace.wall)
      ColourRow(
        "The wall's paint",
        id: 'hillWall:$id',
        value: h.wallColour,
        palette: roadWallPaints,
        allowNone: true,
        noneLabel: 'Bare concrete',
        noneShows: 0xFFC8C2B4,
        onPick: (c) => set(h.copyWith(wallColour: () => c)),
      ),
    if (h.up == HillFace.rock || h.down == HillFace.rock)
      ChoiceRow('Rock', [
        for (final w in ways)
          Choice(
            w.label,
            selected: (h.colourway ?? ways.first.id) == w.id,
            pick: () => set(
              h.copyWith(colourway: () => w.id == ways.first.id ? null : w.id),
            ),
          ),
      ], id: 'hillRock:$id'),
  ];
}

/// The decks: add one; each one's place, size and height, its stairs
/// and ramps (side, place along it, width), removing.
List<PageRow> _deckRows(RoomCtx ctx) {
  final d = ctx.d;
  final c = ctx.controller;
  void change(RoomDeck k) =>
      c.setKeeping(d.withDeck(k), 'It does not fit there');
  final rows = <PageRow>[
    HeadingRow('Decks'),
    if (d.decks.length < RoomDesign.maxDecks)
      ActionRow(
        'Add a deck',
        id: 'addDeck',
        icon: Icons.layers_outlined,
        run: (_) => c.addDeck(),
      ),
    NoteRow(
      d.decks.isEmpty
          ? 'A deck is a floor one level up (a mezzanine, a stage), with '
                'stairs or a ramp down to the floor, or to a lower deck '
                'beside it. Place puts things on it.'
          : 'Place: Level (or Page Up, Page Down) puts the cursor on a deck.',
    ),
  ];
  for (final (i, k) in d.decks.indexed) {
    NumberRow? range(
      String label,
      String id,
      int value,
      int min,
      int max,
      RoomDeck Function(int v) apply,
    ) => max <= min
        ? null
        : NumberRow(
            label,
            id: '$id:${k.id}',
            value: value.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            steps: max - min,
            format: (v) => _metres(v * RoomDesign.cell),
            onChanged: (v) => change(apply(v.round())),
          );
    rows.addAll([
      HeadingRow('Deck ${i + 1} · ${_metres(k.height)} up'),
      ?range(
        'Across',
        'deckX',
        k.x,
        0,
        d.width - k.width,
        (v) => k.copyWith(x: v),
      ),
      ?range(
        'Back to front',
        'deckZ',
        k.z,
        0,
        d.depth - k.depth,
        (v) => k.copyWith(z: v),
      ),
      ?range(
        'Width',
        'deckW',
        k.width,
        RoomDeck.minSize,
        d.width - k.x,
        (v) => k.copyWith(width: v),
      ),
      ?range(
        'Depth',
        'deckD',
        k.depth,
        RoomDeck.minSize,
        d.depth - k.z,
        (v) => k.copyWith(depth: v),
      ),
      NumberRow(
        'Height',
        id: 'deckH:${k.id}',
        value: k.height,
        min: RoomDeck.minHeight,
        max: RoomDeck.maxHeight,
        steps: ((RoomDeck.maxHeight - RoomDeck.minHeight) / RoomDeck.heightStep)
            .round(),
        format: _metres,
        onChanged: (v) => change(k.copyWith(height: (v * 5).round() / 5)),
      ),
      // (A solid ledge: filled to the floor in the walls' finish, no
      // columns, nothing under it: a cave's shelf, a dais.)
      SwitchRow(
        'Solid ledge',
        id: 'deckSolid:${k.id}',
        value: k.solid,
        onChanged: (v) => change(k.copyWith(solid: v)),
      ),
      // (A solid ledge's own face and how high its lip stands: a sewer
      // walkway's concrete edge and low kerb.)
      if (k.solid) ...[
        ChoiceRow('Ledge sides', [
          Choice(
            'Like the walls',
            selected: k.finish == null,
            swatch: roomFinish(d.walls, FinishUse.walls).colour,
            pick: () => change(k.copyWith(finish: () => null)),
          ),
          for (final f in finishesFor(FinishUse.walls))
            Choice(
              f.label,
              selected: f.id == k.finish,
              swatch: f.colour,
              pick: () => change(k.copyWith(finish: () => f.id)),
              picture: () => FinishPicture(f),
            ),
        ], id: 'deckFinish:${k.id}'),
        if (k.rail == null)
          NumberRow(
            'Lip',
            id: 'deckLip:${k.id}',
            value: k.parapetHeight,
            min: 0,
            max: RoomDeck.parapet,
            steps: (RoomDeck.parapet * 20).round(),
            format: _metres,
            onChanged: (v) {
              final lip = (v * 20).round() / 20;
              change(
                k.copyWith(lip: () => lip >= RoomDeck.parapet ? null : lip),
              );
            },
          ),
      ],
      if (!k.solid) ...[
        _deckStyle(
          'Columns',
          'deckColumns:${k.id}',
          'Slim posts',
          RoomDeck.columnStyles,
          k.columns,
          (v) => change(k.copyWith(columns: () => v)),
        ),
        _deckStyle(
          'Arches',
          'deckArches:${k.id}',
          'None',
          RoomDeck.archStyles,
          k.arches,
          (v) => change(k.copyWith(arches: () => v)),
        ),
      ],
      _deckStyle(
        'Edge',
        'deckRail:${k.id}',
        k.solid ? 'Lip' : 'Solid parapet',
        RoomDeck.railStyles,
        k.rail,
        (v) => change(k.copyWith(rail: () => v)),
      ),
      if (k.columns != null ||
          k.arches != null ||
          (k.rail != null && k.rail != 'open'))
        ColourRow(
          'Stone colour',
          id: 'deckTrim:${k.id}',
          value: k.trim,
          palette: deckTrimColours,
          onPick: (v) => change(k.copyWith(trim: () => v)),
          allowNone: true,
          noneLabel: 'Its own',
          help: 'The columns, the arches and the rail',
        ),
      if (k.stairs.length < RoomDeck.maxStairs) ...[
        ActionRow(
          'Add stairs',
          id: 'addStairs:${k.id}',
          icon: Icons.stairs_outlined,
          run: (_) => c.addStairs(k.id),
        ),
        ActionRow(
          'Add a ramp',
          id: 'addRamp:${k.id}',
          icon: Icons.trending_up,
          run: (_) => c.addStairs(k.id, ramp: true),
        ),
      ],
    ]);
    for (final s in k.stairs) {
      void changeStair(RoomStair n) => change(k.withStair(n));
      final (a0, a1) = k.edgeSpan(s.side);
      rows.addAll([
        HeadingRow(
          '${s.ramp ? 'Ramp' : 'Stairs'} · ${s.side.label.toLowerCase()} '
          'edge · ${_metres(s.length(s.riseOf(k)) * RoomDesign.cell)} long'
          '${s.base > 0 ? ', down to a deck' : ''}',
        ),
        ChoiceRow('Side', [
          for (final w in RoomWall.values)
            Choice(
              w.label,
              selected: s.side == w,
              pick: () {
                final (b0, b1) = k.edgeSpan(w);
                final t = s.copyWith(
                  side: w,
                  at: s.at.clamp(b0, (b1 - s.width).clamp(b0, b1)),
                );
                changeStair(deckFlight(d, k, t) ?? t);
              },
            ),
        ], id: 'stairSide:${s.id}'),
        if (a1 - s.width > a0)
          NumberRow(
            'Along',
            id: 'stairAt:${s.id}',
            value: s.at.toDouble(),
            min: a0.toDouble(),
            max: (a1 - s.width).toDouble(),
            steps: a1 - s.width - a0,
            format: (v) => _metres((v - a0) * RoomDesign.cell),
            onChanged: (v) {
              final t = s.copyWith(at: v.round());
              changeStair(deckFlight(d, k, t) ?? t);
            },
          ),
        NumberRow(
          'Width',
          id: 'stairW:${s.id}',
          value: s.width.toDouble(),
          min: RoomStair.minWidth.toDouble(),
          max: RoomStair.maxWidth.toDouble(),
          steps: RoomStair.maxWidth - RoomStair.minWidth,
          format: (v) => _metres(v * RoomDesign.cell),
          onChanged: (v) => changeStair(s.copyWith(width: v.round())),
        ),
        ActionRow(
          'Remove',
          id: 'removeStair:${s.id}',
          icon: Icons.delete_outline,
          run: (_) => change(
            k.copyWith(
              stairs: [
                for (final x in k.stairs)
                  if (x.id != s.id) x,
              ],
            ),
          ),
        ),
      ]);
    }
    rows.add(
      ActionRow(
        'Remove deck',
        id: 'removeDeck:${k.id}',
        icon: Icons.delete_outline,
        run: (_) => c.setKeeping(
          d.copyWith(
            decks: [
              for (final x in d.decks)
                if (x.id != k.id) x,
            ],
          ),
          'Take what is on the deck off first',
        ),
      ),
    );
  }
  return rows;
}

/// Colours for a window's curtains and blinds.
const _clothColours = [
  ('Linen', 0xFFB9A88C),
  ('Cream', 0xFFE4DAC4),
  ('Rust', 0xFF9A5A4C),
  ('Wine', 0xFF6E3038),
  ('Moss', 0xFF5E6A48),
  ('Teal', 0xFF3E6A6E),
  ('Slate', 0xFF4E5868),
  ('Plum', 0xFF5E4668),
  ('Mustard', 0xFFB08A3C),
];

List<PageRow> _openingRows(RoomCtx ctx) {
  final d = ctx.d;
  final c = ctx.controller;
  void change(RoomOpening o) =>
      c.setKeeping(d.withOpening(o), 'It does not fit there');
  final room = d.openings.length < d.openingCap;
  final rows = <PageRow>[
    ChoiceRow(
      'Add',
      [
        for (final (id, label) in const [
          ('plain:door', 'Plain door'),
          ('plain:window', 'Plain window'),
        ])
          Choice(
            label,
            selected: false,
            pick: () => ctx.onHoldOpening(id),
            picture: () => OpeningPicture(id),
          ),
        for (final s in openingStyles)
          Choice(
            s.label,
            selected: false,
            pick: () => ctx.onHoldOpening(s.id),
            picture: () => OpeningPicture(s.id),
          ),
      ],
      id: 'addOpening',
      kind: ChoiceKind.add,
      none: room ? 'Pick a door or window' : 'The walls are full',
      gridTitle: 'DOORS AND WINDOWS',
      tile: 0.8,
    ),
    NoteRow(
      '${d.openings.length} of ${d.openingCap} doors and windows. '
      'The one picked rides the cursor along the nearest wall in Place.'
      '${d.outdoor ? ' Outdoors a door is a gateway in the fence.' : ''}',
    ),
  ];
  final count = <String, int>{};
  for (final o in d.openings) {
    final name = openingName(o);
    final n = count[name] = (count[name] ?? 0) + 1;
    final run = d.runOf(o);
    if (run == null) continue;
    final len = run.length;
    rows.addAll([
      HeadingRow('$name${n > 1 ? ' $n' : ''} · ${runLabel(d, run)} wall'),
      ActionRow(
        'Move',
        id: 'move:${o.id}',
        icon: Icons.open_with,
        run: (_) {
          c.moveOpening(o.id);
          ctx.onHoldOpening('');
        },
      ),
      ChoiceRow('Wall', [
        for (final r in d.wallRuns)
          if (r.length - 2 >= o.width)
            Choice(
              runLabel(d, r),
              selected: r == run,
              pick: () => change(
                o.copyWith(
                  wall: r.side,
                  line: () => r.line == d.outerLine(r.side) ? null : r.line,
                  at: o.at.clamp(r.from + 1, r.to - 1 - o.width),
                ),
              ),
            ),
      ], id: 'wall:${o.id}'),
      if (run.to - 1 - o.width > run.from + 1)
        NumberRow(
          'Along',
          id: 'at:${o.id}',
          value: o.at.toDouble(),
          min: (run.from + 1).toDouble(),
          max: (run.to - 1 - o.width).toDouble(),
          steps: (run.to - run.from - 2 - o.width).clamp(1, 160),
          format: (v) => _metres((v - run.from) * RoomDesign.cell),
          onChanged: (v) => change(o.copyWith(at: v.round())),
        ),
      if (o.level == 1 || raisedProblem(d, o) == null)
        ChoiceRow('Stands on', [
          for (final (level, label) in const [
            (0, 'The floor'),
            (1, 'The deck'),
          ])
            Choice(
              label,
              selected: o.level == level,
              pick: () => change(o.copyWith(level: level)),
            ),
        ], id: 'onLevel:${o.id}'),
      if (o.style == null)
        NumberRow(
          'Width',
          id: 'width:${o.id}',
          value: o.width.toDouble(),
          min: 1,
          max: (len - 3).clamp(2, 6).toDouble(),
          steps: (len - 3).clamp(2, 6) - 1,
          format: (v) => _metres(v * RoomDesign.cell),
          onChanged: (v) => change(o.copyWith(width: v.round())),
        ),
      if (o.styleInfo?.tall != null) ..._tallRows(ctx, o, len, change),
      if (o.kind == OpeningKind.window && !d.outdoor) ...[
        ColourRow(
          'Light',
          id: 'light:${o.id}',
          value: o.light,
          palette: windowLightColours,
          onPick: (v) => change(o.copyWith(light: () => v)),
          allowNone: true,
          noneLabel: 'None',
          help: 'The light it throws into the room',
        ),
        if (o.light != null)
          NumberRow(
            'Strength',
            id: 'power:${o.id}',
            value: o.power,
            min: RoomOpening.minPower,
            max: RoomOpening.maxPower,
            steps: 7,
            format: (v) => '${(v * 100).round()}%',
            onChanged: (v) => change(o.copyWith(power: (v * 4).round() / 4)),
          ),
      ],
      if (o.hinged) ...[
        ChoiceRow('Opens', [
          Choice(
            'Into the room',
            selected: o.swingIn,
            pick: () => change(o.copyWith(swingIn: true)),
          ),
          Choice(
            'Outward',
            selected: !o.swingIn,
            pick: () => change(o.copyWith(swingIn: false)),
          ),
        ], id: 'swing:${o.id}'),
        ChoiceRow('Hinges', [
          Choice(
            'Left',
            selected: o.hingeLeft,
            pick: () => change(o.copyWith(hingeLeft: true)),
          ),
          Choice(
            'Right',
            selected: !o.hingeLeft,
            pick: () => change(o.copyWith(hingeLeft: false)),
          ),
        ], id: 'hinge:${o.id}'),
      ],
      if (o.roll) _liftRow(ctx, o),
      if (o.kind == OpeningKind.window) ...[
        ChoiceRow('Looks like', [
          Choice(
            'Its own glass',
            selected: o.pane == null,
            pick: () => change(o.copyWith(pane: () => null)),
          ),
          for (final k in WindowLook.values)
            Choice(
              k.label,
              selected: o.pane?.look == k,
              pick: () => change(
                o.copyWith(
                  pane: () => o.pane?.copyWith(look: k) ?? InsideWindow(k),
                ),
              ),
            ),
        ], id: 'pane:${o.id}'),
        if (o.pane case final p?) ...[
          if (p.look == WindowLook.curtains || p.look == WindowLook.blinds)
            ColourRow(
              'Curtains and blinds',
              id: 'paneCloth:${o.id}',
              value: p.cloth,
              palette: _clothColours,
              onPick: (v) => change(
                o.copyWith(pane: () => p.copyWith(cloth: v ?? p.cloth)),
              ),
            ),
          SwitchRow(
            'Night outside',
            id: 'paneNight:${o.id}',
            value: p.night,
            onChanged: (v) =>
                change(o.copyWith(pane: () => p.copyWith(night: v))),
          ),
          SwitchRow(
            'Boarded over',
            id: 'paneBoards:${o.id}',
            value: p.boards,
            onChanged: (v) =>
                change(o.copyWith(pane: () => p.copyWith(boards: v))),
          ),
        ],
      ],
      ActionRow(
        'Remove',
        id: 'remove:${o.id}',
        icon: Icons.delete_outline,
        run: (_) => c.set(
          d.copyWith(
            openings: [
              for (final x in d.openings)
                if (x.id != o.id) x,
            ],
          ),
        ),
      ),
    ]);
  }
  return rows;
}

/// [v] metres down to a tall window's step.
double _onStep(double v) =>
    (v / RoomOpening.tallStep + 1e-6).floor() * RoomOpening.tallStep;

/// A tall window's rows: its size, its sill, its glass and the glass's
/// colours ([len]: the cells of its run of wall).
List<PageRow> _tallRows(
  RoomCtx ctx,
  RoomOpening o,
  int len,
  void Function(RoomOpening) change,
) {
  final s = o.styleInfo!;
  final wide = math.min(s.maxCells, len - 2);
  final foot = ctx.d.floorOf(o);
  final room = ctx.d.wallHeight - foot - 0.15 - RoomOpening.minSill;
  double most(double v) =>
      (math.min(v, room) / RoomOpening.tallStep + 1e-6).floor() *
      RoomOpening.tallStep;
  NumberRow metres(
    String label,
    String id,
    double value,
    double min,
    double max,
    RoomOpening Function(double v) set,
  ) => NumberRow(
    label,
    id: '$id:${o.id}',
    value: value,
    min: min,
    max: max,
    steps: ((max - min) / RoomOpening.tallStep).round().clamp(1, 60),
    format: _metres,
    onChanged: (v) => change(set((v * 5).round() / 5)),
  );
  final built = openingHole(ctx.d, o.id);
  final stands = _onStep(
    built == null ? s.top - s.bottom : built.top - built.bottom,
  );
  return [
    if (wide > s.minCells)
      NumberRow(
        s.tall == TallShape.round ? 'Size' : 'Width',
        id: 'width:${o.id}',
        value: o.width.toDouble(),
        min: s.minCells.toDouble(),
        max: wide.toDouble(),
        steps: wide - s.minCells,
        format: (v) => _metres(v * RoomDesign.cell),
        onChanged: (v) => change(o.copyWith(width: v.round())),
      ),
    if (s.tall != TallShape.round)
      metres(
        'Height',
        'tall',
        // (As tall as it stands, up to what the wall takes over its sill.)
        stands,
        RoomOpening.minTall,
        math.max(
          RoomOpening.minTall + RoomOpening.tallStep,
          _onStep(
            math.min(
              RoomOpening.maxTall,
              ctx.d.wallHeight -
                  0.15 -
                  (built?.bottom ?? foot + RoomOpening.minSill),
            ),
          ),
        ),
        // (Left where it stands: no change.)
        (v) => (v - stands).abs() < 0.01 ? o : o.copyWith(tall: () => v),
      ),
    metres(
      'Sill',
      'sill',
      o.sillAt ?? s.bottom,
      RoomOpening.minSill,
      math.max(
        RoomOpening.minSill + RoomOpening.tallStep,
        most(RoomOpening.maxSill + RoomOpening.minTall) - RoomOpening.minTall,
      ),
      (v) => o.copyWith(sillAt: () => v),
    ),
    if (built != null &&
        ((built.top - foot - o.top).abs() > 0.01 ||
            (built.bottom - foot - o.bottom).abs() > 0.01))
      NoteRow(
        'This wall takes it from ${_metres(built.bottom - foot)} '
        'to ${_metres(built.top - foot)} up.',
      ),
    // (Its own glass: not in one of the looks.)
    if (o.pane == null) ...[
      ChoiceRow('Glass', [
        for (final (id, label) in windowGlass)
          Choice(
            label,
            selected: o.glassPattern == id,
            pick: () => change(o.copyWith(glass: () => id)),
            picture: () => GlassPicture(id, o.glassTint, s.tall!),
          ),
      ], id: 'glass:${o.id}'),
      ChoiceRow('Glass colours', [
        for (final (id, label, _) in windowTints)
          Choice(
            label,
            selected: o.glassTint == id,
            pick: () => change(o.copyWith(tint: () => id)),
            picture: () => GlassPicture(o.glassPattern, id, s.tall!),
          ),
      ], id: 'tint:${o.id}'),
    ],
  ];
}

/// A room's lamps and its own light ([RoomLamps]).
List<PageRow> _lampRows(RoomCtx ctx) {
  final d = ctx.d, l = d.lamps;
  String percent(double v) => '${(v * 100).round()}%';
  NumberRow row(
    String label,
    String id,
    double value,
    double min,
    double max,
    double step,
    RoomLamps Function(double v) apply,
    String help,
  ) => NumberRow(
    label,
    id: id,
    value: value,
    min: min,
    max: max,
    steps: ((max - min) / step).round(),
    format: percent,
    help: help,
    onChanged: (v) => ctx.set(d.copyWith(lamps: apply(v))),
  );
  return [
    HeadingRow('Light'),
    // (A yard's own light is its sky's.)
    if (!d.openSky)
      row(
        'Room light',
        'daylight',
        l.daylight,
        RoomLamps.minDaylight,
        RoomLamps.maxDaylight,
        RoomLamps.daylightStep,
        (v) => l.copyWith(daylight: v),
        'The light it has without its lamps: turn it down so they show',
      ),
    row(
      'Lamp brightness',
      'lampBrightness',
      l.brightness,
      RoomLamps.minBrightness,
      RoomLamps.maxBrightness,
      RoomLamps.brightnessStep,
      (v) => l.copyWith(brightness: v),
      'Every lamp in the room',
    ),
    row(
      'Lamp reach',
      'lampReach',
      l.reach,
      RoomLamps.minReach,
      RoomLamps.maxReach,
      RoomLamps.reachStep,
      (v) => l.copyWith(reach: v),
      'How far every lamp lights: less keeps a small room in pools',
    ),
  ];
}

/// The walls' second finish and mouldings ([WallTrim]).
List<PageRow> _wallTrimRows(RoomCtx ctx) {
  final d = ctx.d, t = d.trim;
  void set(WallTrim n) => ctx.set(d.copyWith(trim: n));
  final other = finishesFor(FinishUse.walls)
      .firstWhere((f) => f.id != d.walls)
      .id;
  // (Boards and tiles of the floors' make good panels too.)
  final bands = {
    ...finishesFor(FinishUse.walls),
    ...finishesFor(FinishUse.floor),
  };
  return [
    HeadingRow('Wall details'),
    ChoiceRow('One wall different', [
      Choice(
        'None',
        selected: t.wall == null,
        pick: () => set(t.copyWith(wall: () => null, wallFinish: () => null)),
      ),
      for (final w in RoomWall.values)
        Choice(
          w.label,
          selected: t.wall == w,
          pick: () => set(
            t.copyWith(wall: () => w, wallFinish: () => t.wallFinish ?? other),
          ),
        ),
    ], id: 'ownWall'),
    if (t.wall != null)
      _finishRow(
        ctx,
        'That wall',
        FinishUse.walls,
        t.wallFinish ?? d.walls,
        (id) => d.copyWith(trim: t.copyWith(wallFinish: () => id)),
      ),
    ChoiceRow('Lower band', [
      Choice(
        'None',
        selected: t.band == null,
        pick: () => set(t.copyWith(band: () => null)),
      ),
      for (final f in bands)
        Choice(
          f.label,
          selected: f.id == t.band,
          swatch: f.colour,
          pick: () => set(t.copyWith(band: () => f.id)),
          picture: () => FinishPicture(f),
        ),
    ], id: 'band'),
    if (t.band != null) ...[
      NumberRow(
        'Band height',
        id: 'bandHeight',
        value: t.bandHeight,
        min: WallTrim.minBand,
        max: WallTrim.maxBand,
        steps: ((WallTrim.maxBand - WallTrim.minBand) / WallTrim.bandStep)
            .round(),
        format: _metres,
        onChanged: (v) => set(t.copyWith(bandHeight: (v * 10).round() / 10)),
      ),
      SwitchRow(
        'Rail along the band',
        id: 'bandRail',
        value: t.rail,
        onChanged: (v) => set(t.copyWith(rail: v)),
      ),
    ],
    _deckStyle(
      'Skirting',
      'skirting',
      'None',
      WallTrim.skirtingStyles,
      t.skirting,
      (v) => set(t.copyWith(skirting: () => v)),
    ),
    if (!d.crumbled)
      _deckStyle(
        'Cornice',
        'cornice',
        'None',
        WallTrim.corniceStyles,
        t.cornice,
        (v) => set(t.copyWith(cornice: () => v)),
      ),
    if (t.moulded)
      ColourRow(
        'Moulding colour',
        id: 'mouldColour',
        value: t.colour,
        palette: deckTrimColours,
        onPick: (v) => set(t.copyWith(colour: () => v)),
        allowNone: true,
        noneLabel: 'Cream',
        help: 'The skirting, the rail and the cornice',
      ),
  ];
}

/// A row of styles: [none], or one of [styles].
ChoiceRow _deckStyle(
  String label,
  String id,
  String none,
  List<(String, String)> styles,
  String? now,
  ValueChanged<String?> pick,
) => ChoiceRow(label, [
  Choice(none, selected: now == null, pick: () => pick(null)),
  for (final (style, name) in styles)
    Choice(name, selected: now == style, pick: () => pick(style)),
], id: id);

/// The colours a deck's columns, arches and rail, and the walls'
/// mouldings, are offered in.
const deckTrimColours = <(String, int)>[
  ('Pale stone', 0xFFF0E8D8),
  ('Slate', 0xFF7A8494),
  ('Coal', 0xFF4A4454),
  ('Rose', 0xFFE8A0B0),
  ('Terracotta', 0xFFD8784C),
  ('Brass', 0xFFE0B040),
  ('Moss', 0xFF7C9C5C),
  ('Teal', 0xFF3CA8A0),
  ('Cobalt', 0xFF3C64D0),
  ('Violet', 0xFF8C5CD8),
  ('Hot pink', 0xFFF04C98),
];

/// A roll-up shutter's height: down, half up or up.
ChoiceRow _liftRow(RoomCtx ctx, RoomOpening o, [String label = 'Shutter']) =>
    ChoiceRow(label, [
      for (final (v, name) in const [
        (0.0, 'Down'),
        (0.5, 'Half up'),
        (1.0, 'Up'),
      ])
        Choice(
          name,
          selected: o.lift == v,
          pick: () => ctx.set(ctx.d.withOpening(o.copyWith(lift: v))),
        ),
    ], id: 'lift:${o.id}');

/// [t]'s name with its style, where that is not the cartoon one.
String styledName(RoomObjectType t) => t.style == ObjectStyle.cartoon
    ? t.label
    : '${t.label} (${t.style.label.toLowerCase()})';

List<PageRow> _objectRows(RoomCtx ctx) {
  final d = ctx.d, c = ctx.controller;
  return [
    ChoiceRow('Style', [
      Choice(
        'All',
        selected: c.showStyle == null,
        pick: () => c.pickStyle(null),
      ),
      for (final s in ObjectStyle.values)
        Choice(s.label, selected: c.showStyle == s, pick: () => c.pickStyle(s)),
    ], id: 'objectStyle'),
    ChoiceRow(
      'Add',
      [
        for (final t in roomObjects.where(
          (t) => c.showStyle == null || t.style == c.showStyle,
        ))
          Choice(
            styledName(t),
            selected: false,
            pick: () => ctx.onHold(t.id),
            picture: () => ObjectPicture(t, realistic: d.realistic),
          ),
      ],
      kind: ChoiceKind.add,
      none: 'Pick an object',
      gridTitle: 'OBJECTS',
      tile: 0.8,
    ),
    // (The Item Creator's saved items: picked, one is in hand in Place.)
    if (ctx.items.isEmpty)
      NoteRow('No saved items: the Item Creator saves them')
    else
      ChoiceRow(
        'Items',
        [
          for (final i in ctx.items)
            Choice(
              i.name,
              selected: false,
              pick: () => ctx.onHoldItem(i.item),
              picture: () => SavedItemPicture(i.picture),
            ),
        ],
        id: 'items',
        kind: ChoiceKind.add,
        none: 'Pick an item',
        gridTitle: 'ITEMS',
        tile: 0.8,
      ),
    // (The Car Creator's cars as scenery: picked, one is in hand in
    // Place, every part of it wrecked.)
    if (ctx.cars.isNotEmpty)
      ChoiceRow(
        'Wrecked cars',
        [
          for (final i in ctx.cars)
            Choice(
              i.name,
              selected: false,
              pick: () => ctx.onHoldCar(i.item),
              picture: () => SavedItemPicture(
                i.picture,
                icon: Icons.directions_car_outlined,
              ),
            ),
        ],
        id: 'wrecks',
        kind: ChoiceKind.add,
        none: 'Pick a car',
        gridTitle: 'WRECKED CARS',
        tile: 0.8,
      ),
    NoteRow(
      '${d.objects.length} of ${d.objectCap} objects in the room'
      '${d.objectCap > RoomDesign.maxObjects ? ' (a big space holds more)' : ''}',
    ),
  ];
}

List<PageRow> _placeRows(RoomCtx ctx) {
  final c = ctx.controller;
  final h = c.held;
  final under = c.under;
  final check = c.check;
  final w = c.heldOpening, here = c.openingHere;
  final wCheck = c.openingCheck;
  String name(PlacedObject o) =>
      roomItemDesign(o.item)?.name ??
      (o.car?['name'] is String ? 'Wrecked ${o.car!['name']}' : null) ??
      switch (roomObjectType(o.type)) {
        final t? => styledName(t),
        null => o.type,
      };
  final d = c.design;
  return [
    if (d.decks.isNotEmpty)
      ChoiceRow('Level', [
        Choice('Floor', selected: c.level == 0, pick: () => c.setLevel(0)),
        Choice('Deck', selected: c.level == 1, pick: () => c.setLevel(1)),
      ], id: 'level'),
    NoteRow(
      h != null
          ? 'In hand: ${name(h)}'
          : w != null
          ? 'In hand: ${openingName(w)} '
                '(${_spotWall(c)} wall)'
          : 'In hand: nothing',
    ),
    if (under != null) NoteRow('Here: ${name(under)}'),
    if (under == null && here != null) NoteRow('Here: ${openingName(here)}'),
    if (wCheck != null && wCheck.$2 != null) NoteRow(wCheck.$2!, warn: true),
    if (w != null && w.hinged)
      NoteRow(
        'Turn: opens ${w.swingIn ? 'in' : 'out'}, '
        'hinges ${w.hingeLeft ? 'left' : 'right'}',
      ),
    if (check != null && check.on != null)
      NoteRow('Goes on: ${name(c.design.object(check.on!)!)}'),
    if (check != null && !check.fits) NoteRow(check.problem!, warn: true),
    ..._placeTouchRows(ctx),
    ?_colourRow(ctx),
  ];
}

/// Place by touch: a tap on the floor moves what is in hand (or points at
/// what stands there), and these do what the controller's buttons do.
List<PageRow> _placeTouchRows(RoomCtx ctx) {
  final press = ctx.onPlace;
  if (press == null) return const [];
  final c = ctx.controller;
  final holding = c.held != null || c.heldOpening != null;
  final here = c.under != null || c.openingHere != null;
  final fits =
      (c.check?.fits ?? true) && (c.openingCheck == null || c.shownFits);
  // (A door or window turns only if it has hinges.)
  final opening = c.heldOpening ?? (c.under == null ? c.openingHere : null);
  final turns = opening?.hinged ?? true;
  ActionRow row(
    String label,
    IconData icon,
    PadButton b, {
    bool enabled = true,
  }) => ActionRow(
    label,
    id: 'place:$label',
    icon: icon,
    enabled: enabled,
    run: (_) => press(b),
  );
  return [
    NoteRow(
      holding
          ? 'Tap the floor to move it there. Red: it does not fit there.'
          : here
          ? 'Tap the floor to point at something else.'
          : 'Tap something in the room to pick it, or choose a new thing on '
                'the Objects or Openings page.',
    ),
    if (holding) ...[
      row('Put down', Icons.check, PadButton.south, enabled: fits),
      if (turns) row('Turn', Icons.rotate_left, PadButton.l1),
      row('Put away', Icons.close, PadButton.east),
    ] else if (here) ...[
      row('Pick up', Icons.pan_tool_outlined, PadButton.south),
      if (turns) row('Turn', Icons.rotate_left, PadButton.l1),
      row('Copy', Icons.copy, PadButton.west),
    ],
  ];
}

/// The colourway of what is in hand, or of the object under the cursor:
/// its own look and the world's colourways for its type (left and right
/// step through them; A opens the grid of pictures).
PageRow? _colourRow(RoomCtx ctx) {
  final c = ctx.controller;
  final o = c.colourTarget;
  final t = o == null ? null : roomObjectType(o.type);
  if (o == null || t == null) return null;
  final ways = colourwaysOf(t);
  if (ways.length < 2) return null;
  final now = colourwayOf(t, o.colourway).id;
  return ChoiceRow(
    'Colour',
    [
      for (final w in ways)
        Choice(
          w.label,
          selected: w.id == now,
          swatch: w.isOriginal ? null : w.swatch,
          pick: () => c.setColourway(w.id),
          picture: () =>
              ObjectPicture(t, colourway: w.id, realistic: ctx.d.realistic),
        ),
    ],
    id: 'colourway',
    gridTitle: 'COLOURWAYS',
    tile: 0.8,
  );
}

String _spotWall(RoomController c) {
  final o = c.openingSpot!;
  final r = c.design.runOf(o);
  return (r == null ? o.wall.label : runLabel(c.design, r)).toLowerCase();
}

/// The things in [d] with logic to edit, in the room's order: objects
/// with states, contents, text, a trigger or a second look, then the
/// doors.
List<String> logicThings(RoomDesign d) => [
  for (final o in d.objects)
    if (roomObjectType(o.type)?.tags case final t?
        when t.states.isNotEmpty ||
            t.holds ||
            t.readable != null ||
            t.trigger != null ||
            t.swap != null)
      o.id,
  for (final o in d.openings)
    if (o.kind == OpeningKind.door) o.id,
];

/// Each thing's name as shown: its type's, numbered from the second of
/// a type on ("Floor lamp 2"); a door's with its wall.
Map<String, String> thingNames(RoomDesign d) {
  final out = <String, String>{};
  final seen = <String, int>{};
  for (final o in d.objects) {
    final label = roomObjectType(o.type)?.label ?? o.type;
    final n = seen[label] = (seen[label] ?? 0) + 1;
    out[o.id] = n > 1 ? '$label $n' : label;
  }
  var doors = 0;
  for (final o in d.openings) {
    if (o.kind != OpeningKind.door) continue;
    doors++;
    out[o.id] =
        '${o.roll ? openingName(o) : 'Door $doors'} '
        '(${o.wall.label.toLowerCase()} wall)';
  }
  return out;
}

/// A state as shown ("half": "Half up").
String stateLabel(String v) => switch (v) {
  'half' => 'Half up',
  _ => '${v[0].toUpperCase()}${v.substring(1)}',
};

/// A link's action as shown.
String actionLabel(String a) => switch (a) {
  'toggle' => 'Toggle',
  'on' => 'Switch on',
  'off' => 'Switch off',
  'open' => 'Open',
  'close' => 'Close',
  'unlock' => 'Unlock',
  'lock' => 'Lock',
  _ => a,
};

/// Thing [id]'s state, stepped with left and right.
PageRow _stateRow(RoomCtx ctx, String id, String label, String rowId) {
  final d = ctx.d;
  final now = valueOf(d, id);
  return ChoiceRow(
    label,
    [
      for (final v in statesOf(d, id))
        Choice(
          stateLabel(v),
          selected: v == now,
          pick: () => ctx.controller.setValue(id, v),
        ),
    ],
    id: rowId,
    grid: false,
  );
}

/// Logic: pick a thing (from the list, or by clicking it in the room),
/// then its state, its links (Link to: point the cursor at each target
/// and press A), what it holds and what it says; under that every
/// thing's state at a glance.
List<PageRow> _logicRows(RoomCtx ctx) {
  final d = ctx.d, c = ctx.controller;
  final things = logicThings(d);
  final names = thingNames(d);
  if (things.isEmpty) {
    return [
      NoteRow(
        'Nothing in this room has logic yet: add a lamp, a switch, a key, '
        'a chest or a note (Objects).',
      ),
    ];
  }
  final pick = c.picked;
  final rows = <PageRow>[
    ChoiceRow(
      'Thing',
      [
        for (final id in things)
          Choice(
            names[id] ?? id,
            selected: id == pick,
            pick: () => c.pickThing(id),
          ),
      ],
      id: 'logic:pick',
      none: 'Pick one',
      gridTitle: 'THINGS WITH LOGIC',
    ),
  ];
  if (pick == null) {
    rows.add(
      NoteRow(
        'Pick a thing here or click it in the room: its state, links, '
        'contents and text show below.',
      ),
    );
  } else {
    rows.addAll(_pickedRows(ctx, pick, names));
  }
  final stateful = [
    for (final id in things)
      if (statesOf(d, id).isNotEmpty ||
          (d.object(id) != null && _swap(d, id) != null))
        id,
  ];
  if (stateful.isNotEmpty) rows.add(HeadingRow('Every state'));
  for (final id in stateful) {
    final name = names[id] ?? id;
    if (statesOf(d, id).isNotEmpty) {
      rows.add(_stateRow(ctx, id, name, 'every:$id'));
    }
    final swap = _swap(d, id);
    if (swap != null) rows.add(_swapRow(ctx, id, '$name: $swap', 'alt:$id'));
  }
  return rows;
}

String? _swap(RoomDesign d, String id) {
  final o = d.object(id);
  final t = o == null ? null : roomObjectType(o.type)?.tags;
  return t == null || t.swapAlike ? null : t.swap;
}

/// The row that changes which of its looks thing [id] has.
PageRow thingLookRow(RoomCtx ctx, String id, String rowId) =>
    _swapRow(ctx, id, 'Look', rowId);

PageRow _swapRow(RoomCtx ctx, String id, String label, String rowId) {
  final o = ctx.d.object(id)!;
  // (More looks than two: a choice of them, state `look` past the swap.)
  final tags = roomObjectType(o.type)?.tags;
  if (tags?.looks case final more?) {
    final look = (o.state['look'] as num?)?.toInt() ?? 0;
    final now = look > 0 ? look + 1 : (o.flag('alt') ? 1 : 0);
    final sign = tags!.sign;
    final names = [
      '${sign?.signs.first['label'] ?? 'Original'}',
      tags.swap!,
      ...more,
    ];
    return ChoiceRow(
      sign == null ? 'Look' : 'Sign',
      [
        for (final (i, n) in names.indexed)
          Choice(
            n,
            selected: i == now,
            picture: tags.sign == null
                ? null
                : () => ObjectPicture(
                    roomObjectType(o.type)!,
                    look: i,
                    realistic: ctx.d.realistic,
                  ),
            pick: () => ctx.set(
              ctx.d.withObject(
                o.withState('alt', i == 1).withState('look', i > 1 ? i - 1 : 0),
              ),
            ),
          ),
      ],
      id: rowId,
      grid: sign != null,
      gridTitle: sign == null ? null : 'SIGNS',
    );
  }
  return SwitchRow(
    label,
    id: rowId,
    value: o.flag('alt'),
    onChanged: (v) => ctx.set(ctx.d.withObject(o.withState('alt', v))),
  );
}

/// The picked thing's rows: state, links, contents, text.
List<PageRow> _pickedRows(RoomCtx ctx, String id, Map<String, String> names) {
  final d = ctx.d, c = ctx.controller;
  final o = d.object(id);
  final t = o == null ? null : roomObjectType(o.type)?.tags;
  final rows = <PageRow>[];
  if (statesOf(d, id).isNotEmpty) {
    rows.add(_stateRow(ctx, id, 'State', 'state'));
  }
  final from = d.linksTo(id);
  if (from.isNotEmpty) {
    rows.add(
      NoteRow(
        'Used by: ${[for (final (s, l) in from) '${names[s] ?? s} (${actionLabel(l.action).toLowerCase()})'].join(', ')}',
      ),
    );
  }
  if (o == null || t == null) return rows;
  // Links.
  rows.add(
    ActionRow(
      'Link to…',
      id: 'link',
      icon: Icons.link,
      value: o.links.isEmpty ? 'nothing' : '${o.links.length}',
      enabled: ctx.onPoint != null,
      run: (_) => ctx.onPoint?.call(),
    ),
  );
  if (o.links.isEmpty) {
    rows.add(
      NoteRow(
        t.trigger != null
            ? 'Link it to what it works: point at a lamp, a door or a '
                  'chest and press A.'
            : 'Anything can work other things: point at a lamp, a door '
                  'or a chest and press A.',
      ),
    );
  }
  for (final l in o.links) {
    final name = names[l.target] ?? l.target;
    rows.add(
      ChoiceRow(
        '→ $name',
        [
          for (final a in linkActionsFor(statesOf(d, l.target)))
            Choice(
              actionLabel(a),
              selected: a == l.action,
              pick: () => ctx.set(setLinkAction(ctx.d, id, l.target, a)),
            ),
        ],
        id: 'act:${l.target}',
        grid: false,
      ),
    );
    rows.add(
      ActionRow(
        'Unlink $name',
        id: 'unlink:${l.target}',
        icon: Icons.link_off,
        run: (_) => ctx.set(unlink(ctx.d, id, l.target)),
      ),
    );
  }
  // Contents.
  if (t.holds) {
    void put(RoomItem item) {
      final (next, why) = addItem(ctx.d, id, item);
      next == null ? c.refuse(why!) : ctx.set(next);
    }

    rows.addAll([
      HeadingRow('Contents'),
      ChoiceRow(
        'Put in',
        [
          for (final p in itemPresets)
            Choice(p, selected: false, pick: () => put(RoomItem.named(p))),
        ],
        id: 'put',
        kind: ChoiceKind.add,
        none: o.contents.isEmpty ? 'Empty: pick a thing' : 'Pick a thing',
        gridTitle: 'PUT IN',
      ),
      if (ctx.ask case final ask?)
        ActionRow(
          'Put in something else…',
          id: 'putTyped',
          icon: Icons.keyboard_outlined,
          run: (_) async {
            final name = await ask('Name the thing', '', 24);
            if (name != null && name.trim().isNotEmpty) {
              put(RoomItem.named(name));
            }
          },
        ),
    ]);
    for (final item in o.contents) {
      rows.addAll([
        NumberRow(
          item.name,
          id: 'count:${item.id}',
          value: item.count.toDouble(),
          min: 1,
          max: RoomItem.maxCount.toDouble(),
          steps: RoomItem.maxCount - 1,
          format: (v) => '× ${v.round()}',
          onChanged: (v) =>
              ctx.set(setItemCount(ctx.d, id, item.id, v.round())),
        ),
        ActionRow(
          'Take out ${item.name.toLowerCase()}',
          id: 'out:${item.id}',
          icon: Icons.remove_circle_outline,
          run: (_) => ctx.set(removeItem(ctx.d, id, item.id)),
        ),
      ]);
    }
  }
  // Text.
  if (t.readable != null) {
    final text = o.text;
    rows.addAll([
      HeadingRow('What it says (${t.readable})'),
      ActionRow(
        text == null ? 'Write it' : 'Change it',
        id: 'text',
        icon: Icons.edit_note,
        enabled: ctx.ask != null,
        value: text == null
            ? 'nothing yet'
            : text.length > 18
            ? '${text.substring(0, 17)}…'
            : text,
        run: (_) async {
          final s = await ctx.ask?.call(
            'What it says',
            ctx.d.object(id)?.text ?? '',
            PlacedObject.maxText,
          );
          if (s != null) ctx.set(setText(ctx.d, id, s));
        },
      ),
      if (text != null) NoteRow('"$text"'),
    ]);
  }
  if (t.swapAlike) {
    rows.add(
      NoteRow(
        'Its ${t.swap} look is the same as this one: only trees, bushes '
        'and rocks change.',
      ),
    );
  } else if (t.swap != null) {
    rows.add(_swapRow(ctx, id, 'Look: ${t.swap}', 'alt'));
  }
  return rows;
}

/// The Terrain page: sculpting and painting an outdoor area's ground
/// (terrain.dart). Without a terrain: what it is and the button that
/// makes one (from the ground as it is). With one: Sculpt and paint (the
/// cursor and the pointer use the brush), the brush (what it does, its
/// size, how hard, the ground it paints), Weather it (erosion), and
/// back to flat ground.
List<PageRow> _terrainRows(RoomCtx ctx) {
  final d = ctx.d, c = ctx.controller;
  final t = d.terrain;
  if (t == null) {
    return [
      NoteRow(
        'A terrain is ground you sculpt (raise, lower, smooth, flatten) '
        'and paint with grounds that blend into each other. Things '
        'stand on its slopes; a person walks over it.',
      ),
      if (!d.outdoor)
        NoteRow('Making one takes the room outdoors.')
      else if (d.areas.isNotEmpty)
        NoteRow('The ground patches become terrain as they are.'),
      ActionRow(
        'Make a terrain',
        id: 'makeTerrain',
        icon: Icons.terrain,
        run: (_) => c.makeTerrain(),
      ),
    ];
  }
  String m(double v) {
    final r = (v * 10).round() / 10;
    return r == 0 ? '0m' : '${r < 0 ? '−' : '+'}${r.abs()}m';
  }

  final (lo, hi) = t.span;
  return [
    if (ctx.onSculpt case final go?)
      ActionRow(
        'Sculpt and paint',
        id: 'sculpt',
        icon: Icons.brush,
        value: c.terrainTool.label,
        run: (_) => go(),
      ),
    ChoiceRow(
      'Brush',
      [
        for (final tool in TerrainTool.values)
          Choice(
            tool.label,
            selected: c.terrainTool == tool,
            pick: () => c.setTool(tool: tool),
          ),
      ],
      id: 'terrainTool',
      grid: false,
    ),
    NumberRow(
      'Brush size',
      id: 'brushSize',
      value: c.brushSize,
      min: RoomTerrain.minBrush,
      max: RoomTerrain.maxBrush,
      steps: (RoomTerrain.maxBrush - RoomTerrain.minBrush).round(),
      format: _metres,
      onChanged: (v) => c.setTool(size: v.roundToDouble()),
    ),
    NumberRow(
      'Strength',
      id: 'brushStrength',
      value: c.brushStrength.toDouble(),
      min: RoomTerrain.minStrength.toDouble(),
      max: RoomTerrain.maxStrength.toDouble(),
      steps: RoomTerrain.maxStrength - RoomTerrain.minStrength,
      format: (v) => '${v.round()}',
      onChanged: (v) => c.setTool(strength: v.round()),
    ),
    _groundChoice(
      'Paint with',
      c.paintGround,
      'paintGround',
      (g) => c.setTool(ground: g, tool: TerrainTool.paint),
    ),
    if (paintedGroundNote(c.paintGround) case final note?) NoteRow(note),
    for (final note in hillyPatchNotes(d).take(3)) NoteRow(note),
    NoteRow(
      'Lowest ${m(lo)}, highest ${m(hi)}; '
      '${t.grounds.length + 1} of ${RoomTerrain.maxGrounds + 1} grounds. '
      'The base ground is the Room page\'s Ground.',
    ),
    ActionRow(
      'Weather it (erosion)',
      id: 'erode',
      icon: Icons.water_drop_outlined,
      run: (_) => c.erodeTerrain(),
    ),
    ActionRow(
      'Back to flat ground',
      id: 'dropTerrain',
      icon: Icons.layers_clear_outlined,
      run: (_) => c.dropTerrain(),
    ),
    ..._landformRows(ctx),
    ..._waterRows(ctx),
  ];
}

/// How the water [w] looks (any kind): its depth, colour, shore, wet
/// sand, surf and ice.
List<PageRow> waterLookRows(RoomWater w, void Function(RoomWater) setWater) {
  final shores = [
    ('', 'The land\'s own'),
    ('phPebbles', 'Pebbles'),
    ('phSand', 'Sand'),
    ('phSandWhite', 'White sand'),
    ('phSandCoral', 'Coral sand'),
    ('phSandRipple', 'Rippled sand'),
    ('phGravel', 'Gravel'),
    ('phStones', 'Stony gravel'),
    ('phDirt', 'Earth'),
  ];
  return [
    NumberRow(
      'Depth',
      id: 'waterDepth:${w.id}',
      value: w.depth,
      min: RoomWater.minDepth,
      max: RoomWater.maxDepth,
      steps: ((RoomWater.maxDepth - RoomWater.minDepth) * 10).round(),
      format: _metres,
      onChanged: (v) => setWater(w.copyWith(depth: v)),
    ),
    ChoiceRow('Colour', [
      for (final (name, v) in RoomWater.colours)
        Choice(
          name,
          selected: w.colour == v,
          swatch: v,
          pick: () => setWater(w.copyWith(colour: v)),
        ),
    ], id: 'waterColour:${w.id}'),
    ChoiceRow('Shore', [
      for (final (id, name) in shores)
        Choice(
          name,
          selected: w.shore == id,
          pick: () => setWater(w.copyWith(shore: id)),
        ),
    ], id: 'waterShore:${w.id}'),
    if (w.shore.isNotEmpty)
      NumberRow(
        'Shore width',
        id: 'waterBeach:${w.id}',
        value: w.beach,
        min: 0,
        max: RoomWater.maxBeach,
        steps: (RoomWater.maxBeach * 4).round(),
        format: _metres,
        onChanged: (v) => setWater(w.copyWith(beach: v)),
      ),
    if (w.shore.isNotEmpty)
      SwitchRow(
        'Flat beach',
        id: 'waterFlat:${w.id}',
        help:
            'The shore lies nearly flat from the water out to its '
            'width (a beach to set things on), then the bank rises.',
        value: w.flat,
        onChanged: (v) => setWater(w.copyWith(flat: v)),
      ),
    NumberRow(
      'Wet sand',
      id: 'waterWet:${w.id}',
      value: w.wet,
      min: 0,
      max: RoomWater.maxWet,
      steps: (RoomWater.maxWet * 4).round(),
      format: _metres,
      onChanged: (v) => setWater(w.copyWith(wet: v)),
    ),
    SwitchRow(
      'Surf foam',
      id: 'waterFoam:${w.id}',
      value: w.foam,
      onChanged: (v) => setWater(w.copyWith(foam: v)),
    ),
    SwitchRow(
      'Frozen',
      id: 'waterFrozen:${w.id}',
      value: w.frozen,
      onChanged: (v) => setWater(w.copyWith(frozen: v)),
    ),
  ];
}

/// Lakes and rivers on the terrain (room_kit's water.dart): add one;
/// each one's place (a lake's middle, a river's points), size, depth,
/// colour and shore, removing.
List<PageRow> _waterRows(RoomCtx ctx) {
  final d = ctx.d, c = ctx.controller;
  void change(RoomDesign next) =>
      c.setKeeping(next, 'Something standing there would no longer fit');
  void setWater(RoomWater n) {
    final f = n.fitted;
    if (f == null) return;
    change(
      d.copyWith(waters: [for (final x in d.waters) x.id == f.id ? f : x]),
    );
  }

  final mx = d.width ~/ 2, mz = d.depth ~/ 2;
  final rows = <PageRow>[
    HeadingRow('Water'),
    if (d.waters.length < maxWaters) ...[
      ActionRow(
        'Add a lake',
        id: 'addLake',
        icon: Icons.water,
        run: (_) => change(
          d.copyWith(
            waters: [
              ...d.waters,
              RoomWater(
                id: d.freeId('lake'),
                points: [(mx, mz)],
                width: math.min(12, d.widthM * 0.4),
                length: math.min(9, d.depthM * 0.4),
              ),
            ],
          ),
        ),
      ),
      ActionRow(
        'Add a river',
        id: 'addRiver',
        icon: Icons.waves,
        run: (_) => change(
          d.copyWith(
            waters: [
              ...d.waters,
              RoomWater(
                id: d.freeId('river'),
                kind: WaterKind.river,
                points: [(0, mz), (d.width - 1, mz)],
                width: 3,
                depth: 0.9,
              ),
            ],
          ),
        ),
      ),
    ],
    NoteRow(
      d.waters.isEmpty
          ? 'A lake is a rounded pool; a river runs along its points, '
                'flowing from the first to the last. Each digs its bed '
                'into the land and lies level under its banks, with a shore '
                'of pebbles or sand.'
          : 'The water lies under the lowest of the land round it: dig '
                'or raise the land with the brush to set its height. A '
                'river steps down along its course, never up.',
    ),
  ];
  String cells(double v) => _metres(v * RoomDesign.cell);
  for (final (i, w) in d.waters.indexed) {
    // (The sea has its own rows on the Surroundings page.)
    if (w.kind == WaterKind.sea) {
      rows.add(
        NoteRow('The open sea is set on the Surroundings page (Open sea).'),
      );
      continue;
    }
    final lake = w.kind == WaterKind.lake;
    rows.addAll([
      HeadingRow(
        '${w.kind.label} ${i + 1} · '
        '${lake ? '${_metres(w.width)} × ${_metres(w.length)}' : '${_metres(w.width)} wide'}',
      ),
      if (lake) ...[
        NumberRow(
          'Middle across',
          id: 'waterX:${w.id}',
          value: w.points.first.$1.toDouble(),
          min: 0,
          max: (d.width - 1).toDouble(),
          steps: d.width - 1,
          format: cells,
          onChanged: (v) =>
              setWater(w.copyWith(points: [(v.round(), w.points.first.$2)])),
        ),
        NumberRow(
          'Middle back to front',
          id: 'waterZ:${w.id}',
          value: w.points.first.$2.toDouble(),
          min: 0,
          max: (d.depth - 1).toDouble(),
          steps: d.depth - 1,
          format: cells,
          onChanged: (v) =>
              setWater(w.copyWith(points: [(w.points.first.$1, v.round())])),
        ),
      ],
      NumberRow(
        lake ? 'Size across' : 'Width',
        id: 'waterW:${w.id}',
        value: w.width,
        min: RoomWater.minWidth,
        max: RoomWater.maxWidth,
        steps: ((RoomWater.maxWidth - RoomWater.minWidth) * 2).round(),
        format: _metres,
        onChanged: (v) => setWater(w.copyWith(width: v)),
      ),
      if (lake)
        NumberRow(
          'Size back to front',
          id: 'waterL:${w.id}',
          value: w.length,
          min: RoomWater.minWidth,
          max: RoomWater.maxWidth,
          steps: ((RoomWater.maxWidth - RoomWater.minWidth) * 2).round(),
          format: _metres,
          onChanged: (v) => setWater(w.copyWith(length: v)),
        ),
      ...waterLookRows(w, setWater),
    ]);
    if (!lake) {
      for (final (k, (px, pz)) in w.points.indexed) {
        List<(int, int)> moved((int, int) p) => [
          for (final (j, q) in w.points.indexed) j == k ? p : q,
        ];
        rows.addAll([
          NumberRow(
            'Point ${k + 1} across',
            id: 'waterPX:${w.id}:$k',
            value: px.toDouble(),
            min: 0,
            max: (d.width - 1).toDouble(),
            steps: d.width - 1,
            format: cells,
            onChanged: (v) =>
                setWater(w.copyWith(points: moved((v.round(), pz)))),
          ),
          NumberRow(
            'Point ${k + 1} back to front',
            id: 'waterPZ:${w.id}:$k',
            value: pz.toDouble(),
            min: 0,
            max: (d.depth - 1).toDouble(),
            steps: d.depth - 1,
            format: cells,
            onChanged: (v) =>
                setWater(w.copyWith(points: moved((px, v.round())))),
          ),
        ]);
      }
      if (w.points.length < RoomWater.maxPoints) {
        rows.add(
          ActionRow(
            'Add a point',
            id: 'addWaterPoint:${w.id}',
            icon: Icons.add_location_alt_outlined,
            run: (_) {
              // (On past the last point, the way it was flowing.)
              final (lx, lz) = w.points.last;
              final (bx, bz) = w.points[w.points.length - 2];
              final dx = (lx - bx).sign * 16, dz = (lz - bz).sign * 16;
              setWater(
                w.copyWith(
                  points: [
                    ...w.points,
                    (
                      (lx + dx).clamp(0, d.width - 1),
                      (lz + dz).clamp(0, d.depth - 1),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      }
      if (w.points.length > 2) {
        rows.add(
          ActionRow(
            'Remove the last point',
            id: 'removeWaterPoint:${w.id}',
            icon: Icons.remove_circle_outline,
            run: (_) => setWater(
              w.copyWith(points: w.points.sublist(0, w.points.length - 1)),
            ),
          ),
        );
      }
    }
    rows.add(
      ActionRow(
        'Remove ${w.kind.label.toLowerCase()}',
        id: 'removeWater:${w.id}',
        icon: Icons.delete_outline,
        run: (_) => change(
          d.copyWith(
            waters: [
              for (final x in d.waters)
                if (x.id != w.id) x,
            ],
          ),
        ),
      ),
    );
  }
  return rows;
}

/// Colours for a wall's coping: stone, then painted ones.
const _copings = [
  (RoomLandform.defaultCoping, 'Stone'),
  (0xFFF0ECE2, 'White'),
  (0xFFF2C434, 'Yellow'),
  (0xFFD8483A, 'Red'),
  (0xFF2FA8A0, 'Teal'),
  (0xFF4A68C8, 'Blue'),
  (0xFF3A3640, 'Charcoal'),
];

/// The terrain's levels and ramps: add one; each one's kind, place,
/// size, heights, edge and grounds, removing.
List<PageRow> _landformRows(RoomCtx ctx) {
  final d = ctx.d, c = ctx.controller;
  void change(RoomDesign next) =>
      c.setKeeping(next, 'Something standing there would no longer fit');
  void setForm(RoomLandform n) => change(
    d.copyWith(
      landforms: [
        for (final x in d.landforms) x.id == n.id ? n.fittedTo(d) : x,
      ],
    ),
  );
  RoomLandform fresh(LandformKind kind) {
    final w = math.min(kind == LandformKind.ramp ? 8 : 16, d.width);
    final dp = math.min(16, d.depth);
    return RoomLandform(
      id: d.freeId(kind == LandformKind.ramp ? 'ramp' : 'level'),
      kind: kind,
      x: (d.width - w) ~/ 2,
      z: (d.depth - dp) ~/ 2,
      width: w,
      depth: dp,
    ).fittedTo(d);
  }

  String heightText(double v) => '${(v * 100).round() / 100}m';
  final rows = <PageRow>[
    HeadingRow('Levels and ramps'),
    if (d.landforms.length < maxLandforms) ...[
      ActionRow(
        'Add a level',
        id: 'addLevel',
        icon: Icons.crop_square,
        run: (_) => change(
          d.copyWith(landforms: [...d.landforms, fresh(LandformKind.level)]),
        ),
      ),
      ActionRow(
        'Add a ramp',
        id: 'addRamp',
        icon: Icons.trending_up,
        run: (_) => change(
          d.copyWith(landforms: [...d.landforms, fresh(LandformKind.ramp)]),
        ),
      ),
    ],
    NoteRow(
      d.landforms.isEmpty
          ? 'Hard-edged ground beside the smooth hills: a level is a flat '
                'top at a set height (a plaza, a platform); a ramp is a '
                'straight slope between two heights. Each is edged by a '
                'wall or a straight bank.'
          : 'Heights are over the area\'s zero, not the land: a level '
                'stays flat over a slope. Put a ramp against a level, its '
                'high end at the level\'s height, to walk up to it.',
    ),
  ];
  for (final (i, f) in d.landforms.indexed) {
    final ramp = f.kind == LandformKind.ramp;
    rows.addAll([
      HeadingRow(
        '${f.kind.label} ${i + 1} · ${heightText(f.height)}'
        '${ramp ? ' · ${f.slopeDegrees.round()}° slope' : ''}',
      ),
      ChoiceRow('Kind', [
        for (final k in LandformKind.values)
          Choice(
            k.label,
            selected: f.kind == k,
            pick: () => setForm(f.copyWith(kind: k)),
          ),
      ], id: 'formKind:${f.id}'),
      NumberRow(
        'Across',
        id: 'formX:${f.id}',
        value: f.x.toDouble(),
        min: 0,
        max: (d.width - f.width).toDouble(),
        steps: math.max(1, d.width - f.width),
        format: (v) => _metres(v * RoomDesign.cell),
        onChanged: (v) => setForm(f.copyWith(x: v.round())),
      ),
      NumberRow(
        'Back to front',
        id: 'formZ:${f.id}',
        value: f.z.toDouble(),
        min: 0,
        max: (d.depth - f.depth).toDouble(),
        steps: math.max(1, d.depth - f.depth),
        format: (v) => _metres(v * RoomDesign.cell),
        onChanged: (v) => setForm(f.copyWith(z: v.round())),
      ),
      NumberRow(
        'Width',
        id: 'formW:${f.id}',
        value: f.width.toDouble(),
        min: RoomLandform.minSize.toDouble(),
        max: d.width.toDouble(),
        steps: math.max(1, d.width - RoomLandform.minSize),
        format: (v) => _metres(v * RoomDesign.cell),
        onChanged: (v) => setForm(f.copyWith(width: v.round())),
      ),
      NumberRow(
        'Depth',
        id: 'formD:${f.id}',
        value: f.depth.toDouble(),
        min: RoomLandform.minSize.toDouble(),
        max: d.depth.toDouble(),
        steps: math.max(1, d.depth - RoomLandform.minSize),
        format: (v) => _metres(v * RoomDesign.cell),
        onChanged: (v) => setForm(f.copyWith(depth: v.round())),
      ),
      NumberRow(
        ramp ? 'High end' : 'Height',
        id: 'formH:${f.id}',
        value: f.height,
        min: 0,
        max: RoomLandform.maxHeight,
        steps: (RoomLandform.maxHeight * 10).round(),
        format: heightText,
        onChanged: (v) => setForm(f.copyWith(height: v)),
      ),
      if (ramp) ...[
        NumberRow(
          'Low end',
          id: 'formLow:${f.id}',
          value: f.low,
          min: 0,
          max: RoomLandform.maxHeight,
          steps: (RoomLandform.maxHeight * 10).round(),
          format: heightText,
          onChanged: (v) => setForm(f.copyWith(low: v)),
        ),
        ChoiceRow('Rises', [
          for (final r in RampRise.values)
            Choice(
              r.label,
              selected: f.rise == r,
              pick: () => setForm(f.copyWith(rise: r)),
            ),
        ], id: 'formRise:${f.id}'),
      ],
      ChoiceRow('Edge', [
        for (final e in LandEdge.values)
          Choice(
            e.label,
            selected: f.edge == e,
            pick: () => setForm(f.copyWith(edge: e)),
          ),
      ], id: 'formEdge:${f.id}'),
      if (f.edge == LandEdge.wall)
        SwitchRow(
          'Coping and panels',
          id: 'formTrim:${f.id}',
          value: f.trim,
          onChanged: (v) => setForm(f.copyWith(trim: v)),
        ),
      if (f.edge == LandEdge.wall && f.trim)
        ChoiceRow('Coping colour', [
          for (final (v, name) in _copings)
            Choice(
              name,
              selected: f.cap == v,
              swatch: v,
              pick: () => setForm(f.copyWith(cap: v)),
            ),
        ], id: 'formCap:${f.id}'),
      if (f.edge == LandEdge.bank)
        NumberRow(
          'Bank slope',
          id: 'formAngle:${f.id}',
          value: f.angle,
          min: RoomLandform.minAngle,
          max: RoomLandform.maxAngle,
          steps: ((RoomLandform.maxAngle - RoomLandform.minAngle) / 5).round(),
          format: (v) => '${v.round()}°',
          onChanged: (v) => setForm(f.copyWith(angle: v)),
        ),
      _groundChoice(
        'Top',
        f.top,
        'formTop:${f.id}',
        (g) => setForm(f.copyWith(top: g)),
      ),
      _groundChoice(
        f.edge == LandEdge.wall ? 'Wall' : 'Bank',
        f.side,
        'formSide:${f.id}',
        (g) => setForm(f.copyWith(side: g)),
      ),
      ActionRow(
        'Remove ${f.kind.label.toLowerCase()}',
        id: 'removeForm:${f.id}',
        icon: Icons.delete_outline,
        run: (_) => change(
          d.copyWith(
            landforms: [
              for (final x in d.landforms)
                if (x.id != f.id) x,
            ],
          ),
        ),
      ),
    ]);
  }
  return rows;
}

/// The Spots page: marked spots (room_kit marks.dart) a game puts
/// things at: where the player starts, the exits (and the room each
/// leads to), where people stand, where chests go.
List<PageRow> _markRows(RoomCtx ctx) {
  final d = ctx.d, c = ctx.controller;
  final names = markNames(d.marks);
  final m = c.chosen;
  final i = c.chosenMark;
  return [
    NoteRow(
      'Marked spots for a game: where the player starts, the exits, '
      'where people stand, where chests go, a shop\'s counter, a bed and '
      'where a vehicle is parked. Each is a named point in '
      'the room\'s .glb (start_0, exit_0...), facing its way. New spots go '
      'on the cursor\'s square.',
    ),
    for (final k in MarkKind.values)
      ActionRow(
        'Add ${k == MarkKind.exit ? 'an' : 'a'} ${k.label.toLowerCase()} spot',
        id: 'addMark_${k.name}',
        icon: switch (k) {
          MarkKind.start => Icons.flag_outlined,
          MarkKind.exit => Icons.logout,
          MarkKind.npc => Icons.person_outline,
          MarkKind.chest => Icons.inventory_2_outlined,
          MarkKind.shop => Icons.storefront_outlined,
          MarkKind.bed => Icons.bed_outlined,
          MarkKind.vehicle => Icons.directions_car_outlined,
        },
        run: (_) => c.addMark(k),
      ),
    if (d.marks.isNotEmpty && ctx.onSpots != null)
      ActionRow(
        'Move the spots',
        id: 'moveMarks',
        icon: Icons.open_with,
        run: (_) => ctx.onSpots!(),
      ),
    if (d.marks.isNotEmpty)
      ChoiceRow(
        'Spot',
        [
          for (final (k, n) in names.indexed)
            Choice(n, selected: i == k, pick: () => c.chooseMark(k)),
        ],
        id: 'chosenMark',
        grid: false,
      ),
    if (m != null) ...[
      NumberRow(
        'Facing',
        id: 'markFacing',
        value: m.facing.toDouble(),
        min: 0,
        max: 315,
        steps: 7,
        format: (v) => '${v.round()}°',
        onChanged: (v) => c.setMarkFacing(v.round()),
      ),
      if (m.kind == MarkKind.exit)
        ChoiceRow(
          'Leads to',
          [
            Choice(
              'Not set',
              selected: m.to.isEmpty,
              pick: () => c.setMarkTo(''),
            ),
            for (final r in {...ctx.rooms, if (m.to.isNotEmpty) m.to})
              if (r != d.name)
                Choice(r, selected: m.to == r, pick: () => c.setMarkTo(r)),
          ],
          id: 'markTo',
          grid: false,
        ),
      ActionRow(
        'Take this spot away',
        id: 'removeMark',
        icon: Icons.delete_outline,
        run: (_) => c.removeMark(),
      ),
    ],
    NoteRow(
      'Green: start. Amber: exits. Blue: people. Gold: chests. Pink: shop '
      'counters. Violet: beds. Teal: parked vehicles. The tick '
      'shows the way each faces.',
    ),
  ];
}

List<PageRow> _battleRows(RoomCtx ctx) {
  final d = ctx.d, c = ctx.controller;
  final b = d.battle;
  if (b == null) {
    return [
      NoteRow(
        'A battle setting: spots where the party and the enemies stand, '
        'a battle camera that sees both sides'
        '${d.outdoor ? ', and a far backdrop round the area' : ''}. '
        'They go in the room\'s .glb for a game; what happens in a '
        'battle is up to the game.',
      ),
      ActionRow(
        'Set up a battle',
        id: 'setUpBattle',
        icon: Icons.groups_outlined,
        run: (_) => c.setUpBattle(),
      ),
    ];
  }
  return [
    if (ctx.onSpots case final go?)
      ActionRow(
        'Move the spots',
        id: 'moveSpots',
        icon: Icons.open_with,
        run: (_) => go(),
      ),
    NumberRow(
      'Party',
      id: 'partySpots',
      value: b.party.length.toDouble(),
      min: 1,
      max: RoomBattle.maxParty.toDouble(),
      steps: RoomBattle.maxParty - 1,
      format: (v) => '${v.round()}',
      onChanged: (v) => c.setSpots(v.round(), party: true),
    ),
    NumberRow(
      'Enemies',
      id: 'enemySpots',
      value: b.enemies.length.toDouble(),
      min: 1,
      max: RoomBattle.maxEnemies.toDouble(),
      steps: RoomBattle.maxEnemies - 1,
      format: (v) => '${v.round()}',
      onChanged: (v) => c.setSpots(v.round(), party: false),
    ),
    NumberRow(
      'Huge enemy',
      id: 'hugeSpot',
      value: b.huge == null ? 0 : 1,
      min: 0,
      max: 1,
      steps: 1,
      format: (v) => v.round() == 0 ? 'None' : 'One',
      onChanged: (v) => c.setSideSpots(v.round(), BattleSide.huge),
    ),
    NumberRow(
      'Parked vehicles',
      id: 'vehicleSpots',
      value: b.vehicles.length.toDouble(),
      min: 0,
      max: RoomBattle.maxVehicles.toDouble(),
      steps: RoomBattle.maxVehicles,
      format: (v) => v.round() == 0 ? 'None' : '${v.round()}',
      onChanged: (v) => c.setSideSpots(v.round(), BattleSide.vehicles),
    ),
    if (ctx.onBattleView case final go?)
      ActionRow(
        'Look through the battle camera',
        id: 'battleView',
        icon: Icons.videocam_outlined,
        run: (_) => go(),
      ),
    if (ctx.onBattleCameraHere case final go?)
      ActionRow(
        'Battle camera from this view',
        id: 'battleCameraHere',
        icon: Icons.camera_alt_outlined,
        run: (_) => go(),
      ),
    ActionRow(
      'Frame both sides',
      id: 'battleFramed',
      icon: Icons.crop_free,
      value: b.camera == null ? 'Framed' : 'Set by hand',
      run: (_) => c.setBattleCamera(null),
    ),
    if (d.outdoor)
      ChoiceRow(
        'Backdrop',
        [
          for (final k in BattleBackdrop.values)
            Choice(
              k.label,
              selected: b.backdrop == k,
              pick: () => c.setBackdrop(k),
            ),
        ],
        id: 'backdrop',
        grid: false,
      ),
    if (c.blockedSpots case final n when n > 0)
      NoteRow(
        n == 1
            ? 'Something stands on a spot: move the spot or the thing.'
            : 'Things stand on $n spots: move the spots or the things.',
      ),
    NoteRow(
      'Blue spots are the party, red the enemies; each faces the other '
      'side.${b.huge == null ? '' : ' The purple spot is one huge enemy\'s, in the group\'s place.'}'
      '${b.vehicles.isEmpty ? '' : ' Teal spots are parked vehicles.'} '
      'The camera ${b.camera == null ? 'frames both sides' : 'was set by hand'}.'
      '${d.outdoor ? ' The sky is the Room page\'s.' : ''}',
    ),
    ActionRow(
      'Take the battle set-up away',
      id: 'dropBattle',
      icon: Icons.delete_outline,
      run: (_) => c.dropBattle(),
    ),
  ];
}
