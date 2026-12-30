// Checks the plan with numbers and writes it out as plain data.
//
//   flutter test tool/world_plan/plan_test.dart
//
// Writes `world_plan.json` beside this file (the whole plan: streets with
// their pieces and middle lines, land heights, districts, buildings,
// objects) and prints the check. `--dart-define=STRICT=false` writes it even
// when a check fails.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'checks.dart';
import 'dressing.dart' as dress;
import 'geom.dart';
import 'plan.dart' as plan;

const _strict = bool.fromEnvironment('STRICT', defaultValue: true);

double _r(double v) => (v * 100).round() / 100;

Map<String, Object> planJson(Network net, Land land, Report rep) => {
  'kind': 'worldPlan',
  'version': 1,
  'name': plan.worldName,
  'units': 'metres; the middle at 0,0; +Y up; X east, Z south',
  'size': plan.worldSize,
  'tileSize': plan.tileSize,
  'columns': plan.columns,
  'rows': plan.rows,
  'seaLevel': plan.seaLevel,
  'driveSide': plan.driveSide,
  'districts': plan.districts,
  'roundabouts': plan.roundabouts,
  'streets': [
    for (final st in net.streets.values)
      {
        for (final e in st.data.entries)
          if (!e.key.startsWith('_') && e.key != 'points') e.key: e.value,
        'corners': [
          for (final c in st.corners) [for (final v in c) _r(v)],
        ],
        'length': _r(st.length),
        'steepest': _r((st.data['_steep']! as double) * 100),
        'pieces': [for (final p in st.pieces) p.toJson()],
        'start': [_r(st.pts.first.x), _r(st.pts.first.z), _r(st.pts.first.y)],
        'heading': [_r(st.pts.first.hx), _r(st.pts.first.hz)],
        'spanStations': [
          for (final s in st.spans)
            {'kind': s.$1, 'name': s.$2, 'from': _r(s.$3), 'to': _r(s.$4)},
        ],
        // The middle line every 4 m: [x, z, y].
        'line': [
          for (var i = 0; i < st.pts.length; i += 2)
            [_r(st.pts[i].x), _r(st.pts[i].z), _r(st.pts[i].y)],
          [_r(st.pts.last.x), _r(st.pts.last.z), _r(st.pts.last.y)],
        ],
      },
  ],
  'paths': plan.paths,
  'jumps': plan.jumps,
  'drifts': plan.drifts,
  'places': plan.places,
  'landmarks': plan.landmarks,
  'shore': plan.shore,
  'eastShore': plan.eastShore,
  'hills': plan.hills,
  'areas': plan.areas,
  'waters': plan.waters,
  'linings': plan.linings,
  'walls': plan.walls,
  'tunnelWithTodaysPieces': plan.tunnelWithTodaysPieces,
  'buildings': [
    for (final b in dress.buildings)
      {
        'id': b[0],
        'district': b[1],
        'type': b[2],
        'at': [b[3], b[4]],
        'y': _r(land.at(b[3] as double, b[4] as double)),
        'size': [b[5], b[6]],
        'floors': b[7],
        'faces': b[8],
        'colours': b[9],
        'style': b[10],
      },
  ],
  'objects': [
    for (final o in dress.objects)
      {
        'id': o[0],
        'district': o[1],
        'type': o[2],
        'at': [o[3], o[4]],
        'turn': o[5],
        'colours': o[6],
        'note': o[7],
      },
  ],
  'rules': dress.rules,
  'missing': dress.missing,
  // The land as planned, every 8 m, rows north to south, each west to east.
  'land': {
    'cell': 8,
    'columns': 61,
    'rows': 49,
    'heights': [
      for (var z = -192.0; z <= 192; z += 8)
        [for (var x = -240.0; x <= 240; x += 8) _r(land.at(x, z))],
    ],
  },
  'checks': rep.data,
};

void main() {
  test('the plan holds', () {
    final net = Network();
    final land = Land(net);
    final rep = check(net, land);
    // ignore: avoid_print
    print(rep.lines.join('\n'));
    // ignore: avoid_print
    print(
      'PROBLEMS: ${rep.problems.isEmpty ? 'none' : ''}\n'
      '${rep.problems.map((p) => '  $p').join('\n')}',
    );
    if (_strict) expect(rep.problems, isEmpty);
    final here = Directory.current.path;
    File('$here/tool/world_plan/numbers.md')
        .writeAsStringSync(numbers(net, land));
    File('$here/tool/world_plan/world_plan.json').writeAsStringSync(
      '${const JsonEncoder.withIndent(' ').convert(planJson(net, land, rep))}\n',
    );
  });
}

String _xz(Pt p) => '[${p.x.round()}, ${p.z.round()}]';

/// The exact numbers the creators' side asked for: banks, walls, bridges.
String numbers(Network net, Land land) {
  final o = StringBuffer();
  o.writeln(
    '**Banked bends** (outside up; eased in before the bend starts '
    'and out after it ends; stations are metres along the street from its '
    'start)',
  );
  o.writeln();
  o.writeln(
    '| Bend | Street | Radius | Turns | Angle | From station, place | To station, place | Eased over |',
  );
  o.writeln('|---|---|---|---|---|---|---|---|');
  for (final st in net.streets.values) {
    for (final b in (st.data['banking'] as List? ?? const [])) {
      final m = b as Map;
      final at = (m['at'] as List).cast<double>();
      final s = st.nearest(at[0], at[1]).$1;
      // The run of curve pieces that holds it.
      var a = s, e = s;
      final r = st.at(s).radius;
      while (a > 2 && st.at(a - 2).radius == r) {
        a -= 2;
      }
      while (e < st.length - 2 && st.at(e + 2).radius == r) {
        e += 2;
      }
      final ease = st.kind == 'highway' ? 30 : (r.abs() < 20 ? 8 : 15);
      o.writeln(
        '| ${m['name']} | ${st.id} | ${r.abs().round()} m | '
        '${r > 0 ? 'right' : 'left'} | ${m['degrees']}° | '
        '${a.round()}, ${_xz(st.at(a))} | ${e.round()}, ${_xz(st.at(e))} | $ease m |',
      );
    }
  }
  o.writeln();
  o.writeln(
    '**Bridges** (deck heights are the road\'s; clear = deck over '
    'the land or road under its middle)',
  );
  o.writeln();
  o.writeln(
    '| Bridge | Street | From station, place | To station, place | Span | Road width | Deck at its ends | Rise in the middle | Clear under | Piers |',
  );
  o.writeln('|---|---|---|---|---|---|---|---|---|---|');
  for (final st in net.streets.values) {
    for (final sp in st.spans.where((e) => e.$1 == 'bridge')) {
      final a = st.at(sp.$3),
          b = st.at(sp.$4),
          mid = st.at((sp.$3 + sp.$4) / 2);
      final hump = sp.$2.contains('hump');
      final under = hump
          ? 3.0
          : sp.$2 == 'Stream bridge'
          ? 2.0
          : mid.y - land.at(mid.x, mid.z);
      final span = sp.$4 - sp.$3;
      o.writeln(
        '| ${sp.$2} | ${st.id} | ${sp.$3.round()}, ${_xz(a)} | '
        '${sp.$4.round()}, ${_xz(b)} | ${span.round()} m | '
        '${(st.half * 2).toStringAsFixed(1)} m | ${a.y.toStringAsFixed(1)} / ${b.y.toStringAsFixed(1)} m | '
        '${hump ? '0.9 m over the street 10 m either side (crest ${mid.y.toStringAsFixed(1)} m)' : 'none'} | '
        '${under.toStringAsFixed(1)} m | ${span > 30 ? 'round, every 24 m' : 'none'} |',
      );
    }
  }
  o.writeln(
    '| Low bridge | path lane | [-29, 80] | [-19, 80] | 10 m | 4.0 m | 4.1 / 4.1 m | none | 2.2 m | none |',
  );
  o.writeln(
    '| Underpass | path mill_lane under highway | [-162, -44] | [-172, -62] | 20 m | 4.5 m | lane at 9.5 m, highway over it at 13.5 m | none | 3.0 m | a concrete frame |',
  );
  o.writeln();
  o.writeln(
    '**Retaining walls** (the line is the foot of the face; a wall '
    '"along" a street stands that far out from its middle on that side)',
  );
  o.writeln();
  o.writeln(
    '| Wall | District | Line | Length | Height start / end | Faces | Finish | On top |',
  );
  o.writeln('|---|---|---|---|---|---|---|---|');
  for (final w in plan.walls) {
    String line;
    double len;
    if (w['along'] != null) {
      final st = net.streets[w['along']]!;
      final a = (w['from']! as List).cast<double>(),
          b = (w['to']! as List).cast<double>();
      final sa = st.nearest(a[0], a[1]).$1, sb = st.nearest(b[0], b[1]).$1;
      len = (sb - sa).abs();
      line =
          '${w['along']}, ${w['side']} side, ${w['out']} m out, station '
          '${sa.round()} ${_xz(st.at(sa))} to ${sb.round()} ${_xz(st.at(sb))}';
    } else {
      final l = (w['line']! as List);
      final a = (l.first as List).cast<double>(),
          b = (l.last as List).cast<double>();
      len = (b[0] - a[0]).abs() + (b[1] - a[1]).abs();
      line =
          '[${a[0].round()}, ${a[1].round()}] to [${b[0].round()}, ${b[1].round()}]';
    }
    final h = (w['height']! as List).cast<double>();
    o.writeln(
      '| ${w['name']} | ${w['district']} | $line | ${len.round()} m | '
      '${h[0]} / ${h[1]} m | ${w['faces']} | ${w['finish']} | ${w['top']} |',
    );
  }
  return o.toString();
}
