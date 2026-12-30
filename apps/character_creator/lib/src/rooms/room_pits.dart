// The Room page's pits (indoor rooms): adding one where the cursor is,
// then its place, size and depth, what stands in it, its finishes and
// edge, the stairs down into it, and removing it.
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart';

import '../rows.dart';
import 'room_stage.dart' show FinishPicture;
import 'room_tabs.dart';

/// Metres, short ('3m', '2.5m', '0.35m').
String _m(double v) {
  final r = (v * 100).round() / 100;
  return r == r.roundToDouble() ? '${r.round()}m' : '${r}m';
}

/// The colours a pit's edge can take, besides one that stands out.
const _edgeColours = [
  ('Pale stone', 0xFFCDC3AE),
  ('Slate', 0xFF50505E),
  ('Red', 0xFFC0392B),
  ('Safety yellow', 0xFFE8B81E),
  ('Teal', 0xFF2A9D8F),
  ('Violet', 0xFF6C4AB6),
];

/// The pits: add one; each one's rows.
List<PageRow> pitRows(RoomCtx ctx) {
  final d = ctx.d;
  if (d.outdoor) return const [];
  final c = ctx.controller;
  final rows = <PageRow>[
    HeadingRow('Pits'),
    if (d.pits.length < RoomDesign.maxPits)
      ActionRow(
        'Add a pit',
        id: 'addPit',
        icon: Icons.crop_din,
        run: (_) => c.addPit(),
      ),
    if (d.pits.length < RoomDesign.maxPits)
      ActionRow(
        'Add a pool',
        id: 'addPool',
        icon: Icons.water,
        run: (_) => c.addPit(liquid: PitLiquid.water),
      ),
    NoteRow(
      d.pits.isEmpty
          ? 'A hole in the floor: dry, full of water or bottomless. It goes '
                'where the cursor is, or as near as it fits.'
          : 'Pits side by side open into each other (an L, a pool\'s shallow '
                'and deep end).',
    ),
  ];
  for (final (i, p) in d.pits.indexed) {
    void change(RoomPit n) => c.changePit(n);
    NumberRow? range(
      String label,
      String id,
      int value,
      int min,
      int max,
      RoomPit Function(int v) apply,
    ) => max <= min
        ? null
        : NumberRow(
            label,
            id: '$id:${p.id}',
            value: value.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            steps: max - min,
            format: (v) => _m(v * RoomDesign.cell),
            onChanged: (v) => change(apply(v.round())),
          );
    ChoiceRow finish(
      String label,
      String id,
      FinishUse use,
      String? now,
      String room,
      String own,
      RoomPit Function(String? id) apply,
    ) => ChoiceRow(label, [
      Choice(
        own,
        selected: now == null,
        swatch: roomFinish(room, use).colour,
        pick: () => change(apply(null)),
      ),
      for (final f in finishesFor(use))
        Choice(
          f.label,
          selected: f.id == now,
          swatch: f.colour,
          pick: () => change(apply(f.id)),
          picture: () => FinishPicture(f),
        ),
    ], id: '$id:${p.id}');

    // (A liquid's surface: from just under the rim down to a hand's
    // depth over the floor.)
    final lowest = p.deep - 0.1;
    rows.addAll([
      HeadingRow(
        'Pit ${i + 1} · '
        '${p.bottomless ? 'bottomless' : '${_m(p.deep)} deep'}'
        '${p.wet ? ' · ${_m(p.liquidDepth)} of '
                  '${p.liquid!.label.toLowerCase()}' : ''}',
      ),
      ?range(
        'Across',
        'pitX',
        p.x,
        0,
        d.width - p.width,
        (v) => p.copyWith(x: v),
      ),
      ?range(
        'Back to front',
        'pitZ',
        p.z,
        0,
        d.depth - p.depth,
        (v) => p.copyWith(z: v),
      ),
      ?range(
        'Width',
        'pitW',
        p.width,
        1,
        d.width - p.x,
        (v) => p.copyWith(width: v),
      ),
      ?range(
        'Depth',
        'pitD',
        p.depth,
        1,
        d.depth - p.z,
        (v) => p.copyWith(depth: v),
      ),
      SwitchRow(
        'Bottomless',
        id: 'pitBottomless:${p.id}',
        value: p.bottomless,
        onChanged: (v) => change(p.copyWith(bottomless: v)),
      ),
      if (!p.bottomless) ...[
        NumberRow(
          'How deep',
          id: 'pitDeep:${p.id}',
          value: p.deep,
          min: RoomPit.minDeep,
          max: RoomPit.maxDeep,
          steps: ((RoomPit.maxDeep - RoomPit.minDeep) / RoomPit.deepStep)
              .round(),
          format: _m,
          onChanged: (v) => change(p.copyWith(deep: (v * 10).round() / 10)),
        ),
        ChoiceRow('In it', [
          Choice(
            'Nothing',
            selected: p.liquid == null,
            pick: () => change(p.copyWith(liquid: () => null)),
          ),
          for (final l in PitLiquid.values)
            Choice(
              l.label,
              selected: p.liquid == l,
              swatch: l.colour,
              pick: () =>
                  change(p.copyWith(liquid: () => l, colour: () => null)),
            ),
        ], id: 'pitLiquid:${p.id}'),
        if (p.wet) ...[
          NumberRow(
            'Surface below the floor',
            id: 'pitLevel:${p.id}',
            value: p.level,
            min: RoomPit.minLevel,
            max: lowest,
            steps: ((lowest - RoomPit.minLevel) / RoomPit.levelStep).round(),
            format: _m,
            onChanged: (v) => change(p.copyWith(level: (v * 20).round() / 20)),
          ),
          ColourRow(
            'Liquid colour',
            id: 'pitColour:${p.id}',
            value: p.colour,
            palette: RoomWater.colours,
            allowNone: true,
            noneLabel: 'Its own',
            noneShows: p.liquid!.colour,
            onPick: (v) => change(p.copyWith(colour: () => v)),
          ),
        ],
      ],
      finish(
        'Pit sides',
        'pitWalls',
        FinishUse.walls,
        p.walls,
        d.walls,
        'Like the walls',
        (f) => p.copyWith(walls: () => f),
      ),
      if (!p.bottomless)
        finish(
          'Pit floor',
          'pitFloor',
          FinishUse.floor,
          p.floor,
          d.floor,
          'Like the floor',
          (f) => p.copyWith(floor: () => f),
        ),
      ChoiceRow('Edge', [
        for (final e in PitEdge.values)
          Choice(
            e.label,
            selected: p.edge == e,
            pick: () => change(p.copyWith(edge: e)),
          ),
      ], id: 'pitEdge:${p.id}'),
      if (p.edge != PitEdge.none)
        ColourRow(
          'Edge colour',
          id: 'pitEdgeColour:${p.id}',
          value: p.edgeColour,
          palette: _edgeColours,
          allowNone: true,
          noneLabel: 'Stands out',
          noneShows: pitEdgeColour(p, roomFinish(d.floor, FinishUse.floor)),
          onPick: (v) => change(p.copyWith(edgeColour: () => v)),
        ),
      if (!p.bottomless && p.stairs.length < RoomPit.maxStairs) ...[
        ActionRow(
          'Add stairs down',
          id: 'addPitStairs:${p.id}',
          icon: Icons.stairs_outlined,
          run: (_) => c.addPitStairs(p.id),
        ),
        ActionRow(
          'Add a ramp down',
          id: 'addPitRamp:${p.id}',
          icon: Icons.trending_down,
          run: (_) => c.addPitStairs(p.id, ramp: true),
        ),
      ],
    ]);
    for (final s in p.stairs) {
      void changeStair(RoomStair n) => change(p.withStair(n));
      final (a0, a1) = p.edgeSpan(s.side);
      rows.addAll([
        HeadingRow(
          '${s.ramp ? 'Ramp' : 'Stairs'} down · '
          '${s.side.label.toLowerCase()} edge · '
          '${_m(s.length(p.deep) * RoomDesign.cell)} long',
        ),
        ChoiceRow('Side', [
          for (final w in RoomWall.values)
            Choice(
              w.label,
              selected: s.side == w,
              pick: () {
                // (Where it is along the edge now, or the nearest place
                // clear of its other stairs.)
                final (b0, b1) = p.edgeSpan(w);
                final at = s.at.clamp(b0, (b1 - s.width).clamp(b0, b1));
                final places = [for (var a = b0; a + s.width <= b1; a++) a]
                  ..sort((a, b) => (a - at).abs().compareTo((b - at).abs()));
                changeStair(
                  s.copyWith(
                    side: w,
                    at: places.firstWhere(
                      (a) =>
                          pitStairProblem(d, p, s.copyWith(side: w, at: a)) ==
                          null,
                      orElse: () => at,
                    ),
                  ),
                );
              },
            ),
        ], id: 'pitStairSide:${s.id}'),
        if (a1 - s.width > a0)
          NumberRow(
            'Along',
            id: 'pitStairAt:${s.id}',
            value: s.at.toDouble(),
            min: a0.toDouble(),
            max: (a1 - s.width).toDouble(),
            steps: a1 - s.width - a0,
            format: (v) => _m((v - a0) * RoomDesign.cell),
            onChanged: (v) => changeStair(s.copyWith(at: v.round())),
          ),
        NumberRow(
          'Width',
          id: 'pitStairW:${s.id}',
          value: s.width.toDouble(),
          min: RoomStair.minWidth.toDouble(),
          max: RoomStair.maxWidth.toDouble(),
          steps: RoomStair.maxWidth - RoomStair.minWidth,
          format: (v) => _m(v * RoomDesign.cell),
          onChanged: (v) => changeStair(s.copyWith(width: v.round())),
        ),
        ActionRow(
          'Remove',
          id: 'removePitStair:${s.id}',
          icon: Icons.delete_outline,
          run: (_) => change(
            p.copyWith(
              stairs: [
                for (final x in p.stairs)
                  if (x.id != s.id) x,
              ],
            ),
          ),
        ),
      ]);
    }
    rows.add(
      ActionRow(
        'Remove pit',
        id: 'removePit:${p.id}',
        icon: Icons.delete_outline,
        run: (_) => c.setKeeping(
          d.copyWith(
            pits: [
              for (final x in d.pits)
                if (x.id != p.id) x,
            ],
          ),
          'Something needs it there',
        ),
      ),
    );
  }
  return rows;
}
