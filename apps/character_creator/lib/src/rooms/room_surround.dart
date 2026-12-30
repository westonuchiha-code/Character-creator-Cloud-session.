// The Room Creator's Surroundings page (outdoor areas): what closes an
// area in. The far backdrop round it (hills, mountains, a skyline, a
// harbour), the wires hung between its utility poles, and its walls of
// trees and cut rock along its streets: adding one, choosing which to
// change, then its kind, colourway, street, side, stretch, distance and
// height, and removing it. The page only picks: room_kit builds them.
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart';

import '../rows.dart';
import 'room_tabs.dart';

/// Metres, short ('3m', '2.5m').
String _m(double v) {
  final r = (v * 10).round() / 10;
  return r == r.roundToDouble() ? '${r.round()}m' : '${r}m';
}

/// The wall being changed (the one picked, else the first).
RoomLining? pickedLining(RoomCtx ctx) {
  final all = ctx.d.linings;
  if (all.isEmpty) return null;
  return all.where((l) => l.id == ctx.controller.lining).firstOrNull ??
      all.first;
}

/// The page's rows.
List<PageRow> surroundRows(RoomCtx ctx) {
  final d = ctx.d;
  final c = ctx.controller;
  if (!d.outdoor) {
    return [
      HeadingRow('Surroundings'),
      NoteRow(
        'A far backdrop, pole wires and walls of trees or rock go round '
        'outdoor areas. Make the space outdoors (Room) or make a terrain '
        '(Terrain) first.',
      ),
    ];
  }
  final rows = <PageRow>[
    HeadingRow('Far backdrop'),
    ChoiceRow(
      'Backdrop',
      [
        for (final b in AreaBackdrop.values)
          Choice(
            b.label,
            selected: d.backdrop == b,
            pick: () => ctx.set(d.copyWith(backdrop: b)),
          ),
      ],
      id: 'areaBackdrop',
      help:
          'What stands far off past the area\'s edge, all the way round, '
          'so a road never runs out into empty sky.',
    ),
    HeadingRow('Pole wires'),
    ChoiceRow(
      'Wires',
      [
        Choice(
          'Off',
          selected: !d.wires,
          pick: () => ctx.set(d.copyWith(wires: false)),
        ),
        Choice(
          'On',
          selected: d.wires,
          pick: () => ctx.set(d.copyWith(wires: true)),
        ),
      ],
      id: 'poleWires',
      help:
          'Wires hung from pole to pole between the area\'s utility poles '
          '(Objects, Street group).',
    ),
    HeadingRow('Tree and rock walls'),
  ];
  if (d.streets.isEmpty) {
    rows.add(
      NoteRow(
        'A wall of cedars or pines or a cut rock face follows a street round its '
        'bends and up its slopes. Lay a street first (Terrain, Streets).',
      ),
    );
    if (d.linings.isEmpty) return rows;
  }
  void setAll(List<RoomLining> next) => ctx.set(d.copyWith(linings: next));
  if (d.streets.isNotEmpty && d.linings.length < maxLinings) {
    rows.add(
      ChoiceRow(
        'Add a wall',
        [
          for (final k in LiningKind.values)
            Choice(
              k.label,
              selected: false,
              pick: () {
                final id = d.freeId('lining');
                // (Along the street the picked wall is on, its other
                // side if that one is taken; else the first street.)
                final now = pickedLining(ctx);
                final street = now?.street ?? d.streets.first.id;
                final taken = d.linings.any(
                  (l) => l.street == street && !l.right,
                );
                setAll([
                  ...d.linings,
                  RoomLining(id: id, kind: k, street: street, right: taken),
                ]);
                c.pickLining(id);
              },
            ),
        ],
        id: 'addLining',
        kind: ChoiceKind.add,
        gridTitle: 'ADD A WALL',
      ),
    );
  }
  final l = pickedLining(ctx);
  if (l == null) {
    rows.add(
      NoteRow(
        'A wall closes a road in, so a driving area reads as a place the '
        'whole way along. Where it would cross another road, a building, '
        'water or the area\'s edge it stops and starts again past it.',
      ),
    );
    return rows;
  }
  void setL(RoomLining n) =>
      setAll([for (final x in d.linings) x.id == l.id ? n.fitted() : x]);
  String place(RoomLining x) {
    final i = d.streets.indexWhere((s) => s.id == x.street);
    return i < 0
        ? 'own line'
        : 'street ${i + 1}, ${x.right ? 'right' : 'left'}';
  }

  final type = roomObjectType(l.kind.object);
  final ways = type == null ? const <RoomColourway>[] : colourwaysOf(type);
  rows.addAll([
    if (d.linings.length > 1)
      ChoiceRow('Wall', [
        for (final (i, x) in d.linings.indexed)
          Choice(
            '${i + 1} · ${x.kind.label}, ${place(x)}',
            selected: x.id == l.id,
            pick: () => c.pickLining(x.id),
          ),
      ], id: 'lining'),
    HeadingRow('${l.kind.label} · ${place(l)} · ${_m(l.tall)} high'),
    ChoiceRow('Kind', [
      for (final k in LiningKind.values)
        Choice(
          k.label,
          selected: l.kind == k,
          // (Another kind: its own height and colours.)
          pick: () => setL(
            l.copyWith(kind: k, height: () => null, colourway: () => null),
          ),
        ),
    ], id: 'liningKind'),
    if (ways.length > 1)
      ChoiceRow('Colourway', [
        for (final w in ways)
          Choice(
            w.label,
            selected: (l.colourway ?? originalColourway.id) == w.id,
            pick: () => setL(
              l.copyWith(
                colourway: () => w.id == originalColourway.id ? null : w.id,
              ),
            ),
          ),
      ], id: 'liningColourway'),
    if (l.street != null) ...[
      if (d.streets.length > 1)
        ChoiceRow('Along', [
          for (final (i, s) in d.streets.indexed)
            Choice(
              'Street ${i + 1}',
              selected: s.id == l.street,
              pick: () => setL(
                RoomLining(
                  id: l.id,
                  kind: l.kind,
                  colourway: l.colourway,
                  height: l.height,
                  street: s.id,
                  right: l.right,
                  from: l.from,
                  to: l.to,
                  out: l.out,
                ),
              ),
            ),
        ], id: 'liningStreet'),
      ChoiceRow(
        'Side',
        [
          Choice(
            'Left',
            selected: !l.right,
            pick: () => setL(l.copyWith(right: false)),
          ),
          Choice(
            'Right',
            selected: l.right,
            pick: () => setL(l.copyWith(right: true)),
          ),
        ],
        id: 'liningSide',
        help: 'Left or right of the way the street was laid.',
      ),
      NumberRow(
        'From',
        id: 'liningFrom',
        value: l.from,
        min: 0,
        max: 1,
        steps: 20,
        format: (v) => '${(v * 100).round()}%',
        onChanged: (v) => setL(l.copyWith(from: v, to: v > l.to ? v : l.to)),
        help: 'Where along the street the wall starts.',
      ),
      NumberRow(
        'To',
        id: 'liningTo',
        value: l.to,
        min: 0,
        max: 1,
        steps: 20,
        format: (v) => '${(v * 100).round()}%',
        onChanged: (v) =>
            setL(l.copyWith(to: v, from: v < l.from ? v : l.from)),
        help: 'Where along the street the wall ends.',
      ),
      NumberRow(
        'Out from the road',
        id: 'liningOut',
        value: l.out,
        min: 0,
        max: RoomLining.maxOut,
        steps: 24,
        format: _m,
        onChanged: (v) => setL(l.copyWith(out: v)),
        help: 'How far beyond the pavement or guardrail it stands.',
      ),
    ],
    NumberRow(
      'Height',
      id: 'liningHeight',
      value: l.tall,
      min: l.kind.low,
      max: l.kind.high,
      steps: ((l.kind.high - l.kind.low) * 2).round(),
      format: _m,
      onChanged: (v) => setL(l.copyWith(height: () => v)),
    ),
    ActionRow(
      'Remove this wall',
      id: 'removeLining',
      icon: Icons.delete_outline,
      run: (_) => setAll([
        for (final x in d.linings)
          if (x.id != l.id) x,
      ]),
    ),
  ]);
  return rows;
}
