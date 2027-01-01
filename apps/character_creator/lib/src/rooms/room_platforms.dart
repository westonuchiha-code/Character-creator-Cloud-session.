// The Room Creator's Platforms page: adding a moving platform, choosing
// which one to change, then what it is made of, its size and height, how
// it moves and that way's own numbers, and what starts it.
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart';

import '../rows.dart';
import 'room_stage.dart';
import 'room_tabs.dart';

String _n(double v) {
  final s = v.toStringAsFixed(2);
  return s.replaceFirst(RegExp(r'\.?0+$'), '');
}

String _m(double v) => '${_n(v)}m';
String _s(double v) => '${_n(v)}s';
String _speed(double v) => '${_n(v)}m/s';

double _degrees(double v) => (v * 57.29578 * 100).round() / 100;
double _radians(double v) => v / 57.29578;

/// The platform being changed (the one picked, else the first).
PlacedObject? pickedPlatform(RoomCtx ctx) {
  final all = [
    for (final o in ctx.d.objects)
      if (o.platform != null) o,
  ];
  return all.where((o) => o.id == ctx.controller.platform).firstOrNull ??
      all.firstOrNull;
}

/// The page's rows.
List<PageRow> platformRows(RoomCtx ctx) {
  final d = ctx.d, c = ctx.controller;
  final all = [
    for (final o in d.objects)
      if (o.platform != null) o,
  ];
  final rows = <PageRow>[
    HeadingRow('Moving platforms'),
    ChoiceRow(
      'Add a platform',
      [
        for (final made in PlatformMade.values)
          Choice(
            made.label,
            selected: false,
            pick: () => ctx.onHoldPlatform(made),
            picture: () => ObjectPicture(
              platformObjectType(RoomPlatform.of(made).typeId)!,
              realistic: d.realistic,
            ),
          ),
      ],
      id: 'addPlatform',
      kind: ChoiceKind.add,
      gridTitle: 'ADD A PLATFORM',
    ),
  ];
  final o = pickedPlatform(ctx);
  if (o == null) {
    return rows..add(
      NoteRow(
        'A platform to stand on that moves: pick what it is made of, put it '
        'down, then choose how it moves here.',
      ),
    );
  }
  final p = o.platform!, m = p.motion, k = m.kind;
  void change(RoomPlatform next) {
    final (n, why) = changePlatform(d, o.id, next);
    n == null ? c.refuse(why!) : ctx.set(n);
  }

  void move(PlatformMotion next) => change(p.copyWith(motion: next));
  PageRow number(
    String label,
    String id,
    double value,
    double min,
    double max,
    double step,
    String Function(double) format,
    PlatformMotion Function(double) apply,
  ) => NumberRow(
    label,
    id: 'platform:$id',
    value: value.clamp(min, max),
    min: min,
    max: max,
    steps: ((max - min) / step).round(),
    format: format,
    onChanged: (v) => move(apply(v)),
  );
  PageRow speed([String label = 'Speed']) => number(
    label,
    'speed',
    m.speed,
    PlatformMotion.minSpeed,
    PlatformMotion.maxSpeed,
    0.25,
    _speed,
    (v) => m.copyWith(speed: v),
  );
  PageRow hold(String label) => number(
    label,
    'hold',
    m.hold,
    0.1,
    10,
    0.1,
    _s,
    (v) => m.copyWith(hold: v),
  );
  PageRow pause(String label) => number(
    label,
    'pause',
    m.pause,
    0,
    10,
    0.1,
    _s,
    (v) => m.copyWith(pause: v),
  );
  PageRow back(String label) => number(
    label,
    'back',
    m.back,
    0.1,
    10,
    0.1,
    _s,
    (v) => m.copyWith(back: v),
  );
  PageRow depth(String label) => number(
    label,
    'depth',
    m.depth,
    0.5,
    15,
    0.25,
    _m,
    (v) => m.copyWith(depth: v),
  );
  // (A place on its way, from where it rests: three rows.)
  List<PageRow> place(
    String id,
    PlatformPoint at,
    PlatformMotion Function(PlatformPoint) apply,
  ) => [
    number('Goes across', '${id}X', at.$1, -20, 20, 0.25, _m, (v) {
      return apply((v, at.$2, at.$3));
    }),
    number('Goes up', '${id}Y', at.$2, -10, 10, 0.25, _m, (v) {
      return apply((at.$1, v, at.$3));
    }),
    number('Goes along', '${id}Z', at.$3, -20, 20, 0.25, _m, (v) {
      return apply((at.$1, at.$2, v));
    }),
  ];
  const cell = RoomDesign.cell;
  final kept = platformKept(d, o);
  // (As low as its top goes, in the slider's tenths: the floor's level is
  // one of them.)
  final low = platformLowest(d, o, p);
  final overPit = low < 0;
  final least = overPit ? ((low + p.thick) * 10 - 1e-6).ceil() / 10 : 0.1;
  rows.addAll([
    if (all.length > 1)
      ChoiceRow('Platform', [
        for (final (i, x) in all.indexed)
          Choice(
            '${i + 1} · ${x.platform!.made.label}, '
            '${x.platform!.motion.kind.label.toLowerCase()}',
            selected: x.id == o.id,
            pick: () => c.pickPlatform(x.id),
          ),
      ], id: 'platform'),
    HeadingRow(
      '${p.made.label} · ${_m(p.width * cell)} × ${_m(p.depth * cell)}',
    ),
    ChoiceRow('Moves', [
      for (final v in PlatformKind.values)
        Choice(
          v.label,
          selected: v == k,
          // (Its thickness and height are the new way's own; so are its
          // numbers.)
          // (One down in a pit, or level with the floor, stays there.)
          pick: () {
            if (v == k) return;
            final next = p.moving(v);
            change(p.top < p.thick ? next.copyWith(top: p.top) : next);
          },
        ),
    ], id: 'platformKind'),
    NoteRow(k.about),
    if (kept < 1)
      NoteRow(
        kept == 0
            ? 'Something is in its way: it stays where it is.'
            : 'It stops short of what is in its way: '
                  '${(kept * 100).round()}% of its way is clear.',
        warn: true,
      ),
    ...switch (k) {
      PlatformKind.glide => [
        ...place('to', m.to, (v) => m.copyWith(to: v)),
        speed(),
        pause('Waits at each end'),
      ],
      PlatformKind.circle => [
        number('How wide', 'radius', m.radius, 0.5, 15, 0.25, _m, (v) {
          return m.copyWith(radius: v);
        }),
        speed(),
      ],
      PlatformKind.ride => [
        ...place('to', m.to, (v) => m.copyWith(to: v)),
        speed(),
        pause('Goes back after'),
      ],
      PlatformKind.sink => [depth('Sinks'), speed()],
      PlatformKind.crumble => [
        hold('Shakes for'),
        depth('Falls'),
        back('Comes back after'),
      ],
      PlatformKind.spring => [
        number('Throws', 'launch', m.launch, 0.5, 12, 0.25, _m, (v) {
          return m.copyWith(launch: v);
        }),
      ],
      PlatformKind.swing => [
        number('Chains', 'hang', m.hang, 0.5, 12, 0.25, _m, (v) {
          return m.copyWith(hang: v);
        }),
        number('Swings', 'arc', m.arc, 0.1, 1.2, 0.05, (v) {
          return '${(v * 57.29578).round()}°';
        }, (v) => m.copyWith(arc: v)),
        number('There and back in', 'period', m.period, 1, 12, 0.1, _s, (v) {
          return m.copyWith(period: v);
        }),
      ],
      PlatformKind.blink => [hold('There for'), back('Gone for')],
      PlatformKind.path => [..._pathRows(m, place, move), speed()],
      PlatformKind.crush => [
        hold('Waits up'),
        depth('Falls'),
        pause('Stays down'),
        speed('Winds up at'),
      ],
      PlatformKind.turn => [
        number('Turns', 'spin', _degrees(m.spin.abs()), 5, 180, 5, (v) {
          return '${v.round()}° a second';
        }, (v) => m.copyWith(spin: _radians(v) * (m.spin < 0 ? -1 : 1))),
        ChoiceRow('Which way', [
          for (final (name, way) in const [('Left', 1), ('Right', -1)])
            Choice(
              name,
              selected: (m.spin < 0 ? -1 : 1) == way,
              pick: () => move(m.copyWith(spin: m.spin.abs() * way)),
            ),
        ], id: 'platformWay'),
        ChoiceRow('Stops', [
          for (final (name, n) in const [
            ('Never', 0),
            ('Every half turn', 2),
            ('Every third of a turn', 3),
            ('Every quarter turn', 4),
            ('Every eighth of a turn', 8),
          ])
            Choice(
              name,
              selected: m.stops == n,
              pick: () => move(m.copyWith(stops: n)),
            ),
        ], id: 'platformStops'),
        if (m.stops > 0) pause('Stops for'),
        // (Where the axis stands, from its middle.)
        for (final (label, id, v, set) in [
          (
            'Axis across',
            'aboutX',
            m.about.$1,
            (double v) => (v, 0.0, m.about.$3),
          ),
          (
            'Axis along',
            'aboutZ',
            m.about.$3,
            (double v) => (m.about.$1, 0.0, v),
          ),
        ])
          number(
            label,
            id,
            v,
            -10,
            10,
            0.25,
            _m,
            (v) => m.copyWith(about: set(v)),
          ),
      ],
      PlatformKind.drop => [
        number('Hangs up by', 'rise', m.rise, 0, 10, 0.25, _m, (v) {
          return m.copyWith(rise: v);
        }),
      ],
    },
    if (k.clock)
      number('Starts part way', 'phase', m.phase, 0, 0.95, 0.05, (v) {
        return '${(v * 100).round()}%';
      }, (v) => m.copyWith(phase: v)),
    SwitchRow(
      k == PlatformKind.drop ? 'Let down' : 'Working',
      id: 'platformOn',
      value: o.value != 'off',
      onChanged: (v) => ctx.set(d.withObject(o.withValue(v ? 'on' : 'off'))),
    ),
    NoteRow(
      'A lever, a plate or a switch can start and stop it: link one to it '
      'on the Logic page.',
    ),
    SwitchRow(
      'Goes through walls',
      id: 'platformThrough',
      value: p.throughWalls,
      onChanged: (v) => change(p.copyWith(throughWalls: v)),
    ),
    HeadingRow('Its shape'),
    ChoiceRow('Made of', [
      for (final v in PlatformMade.values)
        Choice(
          v.label,
          selected: v == p.made,
          // (As thin as it was if that was as thin as it goes.)
          pick: () => change(
            p.copyWith(made: v, thick: p.thick == p.made.thick ? 0 : p.thick),
          ),
        ),
    ], id: 'platformMade'),
    ChoiceRow('Shape', [
      for (final (name, round) in const [('Square', false), ('Round', true)])
        Choice(
          name,
          selected: p.round == round,
          pick: () => change(p.copyWith(round: round)),
        ),
    ], id: 'platformRound'),
    thingLookRow(ctx, o.id, 'platformLook'),
    for (final (label, id, v, set) in [
      ('Across', 'width', p.width, (int v) => p.copyWith(width: v)),
      if (!p.round) ('Along', 'long', p.depth, (int v) => p.copyWith(depth: v)),
    ])
      NumberRow(
        label,
        id: 'platform:$id',
        value: v.toDouble(),
        min: RoomPlatform.minCells.toDouble(),
        max: RoomPlatform.maxCells.toDouble(),
        steps: RoomPlatform.maxCells - RoomPlatform.minCells,
        format: (v) => _m(v * cell),
        onChanged: (v) => change(set(v.round())),
      ),
    NumberRow(
      'Thick',
      id: 'platform:thick',
      value: p.thick.clamp(0.1, 3),
      min: 0.1,
      max: 3,
      steps: 29,
      format: _m,
      onChanged: (v) => change(p.copyWith(thick: v)),
    ),
    NumberRow(
      'Its top',
      id: 'platform:top',
      value: p.top.clamp(least, 15),
      min: least,
      max: 15,
      steps: ((15 - least) * 10).round(),
      format: _m,
      onChanged: (v) => change(p.copyWith(top: (v * 10).round() / 10)),
    ),
    if (overPit) ...[
      ActionRow(
        'Level with the floor',
        id: 'platformLevel',
        icon: Icons.horizontal_rule,
        run: (_) => change(p.copyWith(top: 0)),
      ),
      NoteRow(
        'It is over a pit: its top can be level with the floor (0 m), so it '
        'looks like floor until it goes, or lower, down to the pit\'s floor. '
        'Swing and Let down go here only where their chains reach the '
        'ceiling: a frame\'s posts need a floor.',
      ),
    ],
    ActionRow(
      'Turn',
      id: 'platformTurn',
      icon: Icons.rotate_left,
      run: (_) {
        final (n, why) = placeObject(
          d,
          o.type,
          o.x,
          o.z,
          (o.turn + 1) % 4,
          id: o.id,
          from: o,
          level: o.level,
        );
        n == null ? c.refuse(why!) : ctx.set(n);
      },
    ),
    ActionRow(
      'Remove platform',
      id: 'removePlatform',
      icon: Icons.delete_outline,
      run: (_) {
        final (n, why) = removeObject(d, o.id);
        n == null ? c.refuse(why!) : ctx.set(n);
      },
    ),
  ]);
  return rows;
}

/// A path's points, each with its place, and adding and taking away.
List<PageRow> _pathRows(
  PlatformMotion m,
  List<PageRow> Function(
    String id,
    PlatformPoint at,
    PlatformMotion Function(PlatformPoint) apply,
  )
  place,
  void Function(PlatformMotion) move,
) => [
  for (final (i, at) in m.path.indexed) ...[
    HeadingRow('Point ${i + 1}'),
    ...place('p$i', at, (v) => m.copyWith(path: [...m.path]..[i] = v)),
    if (m.path.length > 1)
      ActionRow(
        'Take point ${i + 1} away',
        id: 'platformPoint-$i',
        icon: Icons.remove,
        run: (_) => move(m.copyWith(path: [...m.path]..removeAt(i))),
      ),
  ],
  if (m.path.length < PlatformMotion.maxPoints)
    ActionRow(
      'Add a point',
      id: 'platformPoint+',
      icon: Icons.add,
      run: (_) {
        // (Half way back to where it starts.)
        final (x, y, z) = m.path.last;
        double half(double v) => (v * 2).round() / 4;
        move(m.copyWith(path: [...m.path, (half(x), half(y), half(z))]));
      },
    ),
  HeadingRow('All the way round'),
];
