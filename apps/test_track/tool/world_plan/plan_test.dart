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
    File('$here/tool/world_plan/world_plan.json').writeAsStringSync(
      '${const JsonEncoder.withIndent(' ').convert(planJson(net, land, rep))}\n',
    );
  });
}
