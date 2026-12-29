// The plan checked with numbers: bends against grip, slopes, junctions,
// crossings, water, the tunnel's cover, lengths, loops and what a tile holds.
library;

import 'dart:math' as math;

import 'dressing.dart' as dress;
import 'geom.dart';
import 'plan.dart' as plan;

/// The loops and runs: [street, from [x, z], to [x, z]] stretches driven in
/// order; a roundabout as ['ring:<id>', share of the ring].
const loops = <Map<String, Object>>[
  {
    'id': 'town_lap',
    'name': 'Town lap',
    'fun':
        'Four streets and the plaza ring: two drops toward the sea, the '
        'hump bridge, the long seafront to breathe on.',
    'closed': true,
    'run': [
      [
        'high_e',
        [-44.0, 20.0],
        [37.0, 24.0],
      ],
      [
        'east',
        [37.0, 24.0],
        [37.0, 111.0],
      ],
      [
        'coast',
        [37.0, 111.0],
        [-150.0, 108.0],
      ],
      [
        'west',
        [-150.0, 108.0],
        [-150.0, 22.0],
      ],
      [
        'high',
        [-150.0, 22.0],
        [-72.0, 20.0],
      ],
      ['ring:plaza', 0.5],
    ],
  },
  {
    'id': 'sprint',
    'name': 'Highway sprint',
    'fun':
        'West gate to the cape: uphill out of the roundabout, the big '
        'bend, flat out over the viaduct, the tunnel bend, daylight and the '
        'sea, hard on the brakes for the cape bend.',
    'closed': false,
    'run': [
      [
        'highway',
        [-200.0, 98.0],
        [215.0, 57.5],
      ],
      [
        'coast',
        [215.0, 57.5],
        [163.0, 117.0],
      ],
    ],
  },
  {
    'id': 'ring',
    'name': 'The ring',
    'fun':
        'The sprint and the whole coast road back: the fast lap, and the '
        'road every other loop touches.',
    'closed': true,
    'run': [
      [
        'highway',
        [-200.0, 98.0],
        [215.0, 57.5],
      ],
      [
        'coast',
        [215.0, 57.5],
        [-186.0, 112.0],
      ],
      ['ring:westgate', 0.75],
    ],
  },
  {
    'id': 'beach_road',
    'name': 'Beach road',
    'fun':
        'The seafront from the cape to the west gate: one long curve '
        'round the bay, palms on one side, shop fronts on the other.',
    'closed': false,
    'run': [
      [
        'coast',
        [163.0, 117.0],
        [-186.0, 112.0],
      ],
    ],
  },
  {
    'id': 'pass',
    'name': 'The pass, up and down',
    'fun':
        'Up through the cedars and the cedar hairpin, over the summit '
        'with the whole map below, down three stacked hairpins to the sea; '
        'back to the start through the town.',
    'closed': true,
    'run': [
      [
        'pass',
        [64.0, 26.0],
        [84.0, 121.0],
      ],
      [
        'coast',
        [84.0, 121.0],
        [37.0, 111.0],
      ],
      [
        'east',
        [37.0, 111.0],
        [37.0, 24.0],
      ],
      [
        'high_e',
        [37.0, 24.0],
        [64.0, 26.0],
      ],
    ],
  },
  {
    'id': 'grand',
    'name': 'The long loop',
    'fun':
        'Everything once: plaza, hump bridge, the pass up and down, the '
        'seafront, the west gate, the highway and the tunnel, the cape bend, '
        'and up the avenue home.',
    'closed': true,
    'run': [
      [
        'high_e',
        [-44.0, 20.0],
        [64.0, 26.0],
      ],
      [
        'pass',
        [64.0, 26.0],
        [84.0, 121.0],
      ],
      [
        'coast',
        [84.0, 121.0],
        [-186.0, 112.0],
      ],
      ['ring:westgate', 0.75],
      [
        'highway',
        [-200.0, 98.0],
        [215.0, 57.5],
      ],
      [
        'coast',
        [215.0, 57.5],
        [-58.0, 98.0],
      ],
      [
        'avenue',
        [-58.0, 98.0],
        [-58.0, 34.0],
      ],
      ['ring:plaza', 0.75],
    ],
  },
];

/// A loop's line: points with the bend radius at each.
List<Pt> loopLine(Network net, Map<String, Object> loop) {
  final out = <Pt>[];
  for (final leg in (loop['run']! as List)) {
    final l = leg as List;
    final id = l[0] as String;
    if (id.startsWith('ring:')) {
      final r = net.rings[id.substring(5)]!;
      final rad = r['radius']! as double;
      final at = (r['at']! as List).cast<double>();
      final from = out.last;
      final share = l[1] as double;
      // Round the island, the way traffic keeping left goes (clockwise).
      final a0 = math.atan2(from.z - at[1], from.x - at[0]);
      final n = (2 * math.pi * rad * share / 2).ceil();
      for (var k = 1; k <= n; k++) {
        final a = a0 + 2 * math.pi * share * k / n;
        out.add(
          Pt(
            at[0] + rad * math.cos(a),
            at[1] + rad * math.sin(a),
            r['y']! as double,
            0,
            -math.sin(a),
            math.cos(a),
            rad,
            0,
          ),
        );
      }
      continue;
    }
    final st = net.streets[id]!;
    final a = (l[1] as List).cast<double>(), b = (l[2] as List).cast<double>();
    final sa = st.nearest(a[0], a[1]).$1, sb = st.nearest(b[0], b[1]).$1;
    final n = ((sb - sa).abs() / 2).ceil();
    for (var k = 0; k <= n; k++) {
      final p = st.at(sa + (sb - sa) * k / n);
      final back = sb < sa;
      out.add(
        Pt(
          p.x,
          p.z,
          p.y,
          0,
          back ? -p.hx : p.hx,
          back ? -p.hz : p.hz,
          back ? -p.radius : p.radius,
          back ? -p.grade : p.grade,
        ),
      );
    }
  }
  return out;
}

/// Length and time of a line driven at [top] km/h where the bends allow:
/// a car that speeds up as a kei car can and brakes at 0.8 g.
(double metres, double seconds) drive(
  List<Pt> line,
  double top, {
  bool closed = false,
}) {
  final n = line.length;
  final ds = List<double>.filled(n, 0);
  for (var i = 1; i < n; i++) {
    ds[i] = math.sqrt(
      math.pow(line[i].x - line[i - 1].x, 2) +
              math.pow(line[i].z - line[i - 1].z, 2)
          as double,
    );
  }
  final v = List<double>.generate(n, (i) {
    final r = line[i].radius.abs();
    final vmax = r == 0 ? 1e9 : math.sqrt(designGrip * gravity * r);
    return math.min(top / 3.6, vmax);
  });
  if (!closed) v[0] = math.min(v[0], 8);
  for (var pass = 0; pass < 2; pass++) {
    for (var i = 1; i < n; i++) {
      final a = math.min(4.0, 50 / math.max(v[i - 1], 1));
      v[i] = math.min(v[i], math.sqrt(v[i - 1] * v[i - 1] + 2 * a * ds[i]));
    }
    for (var i = n - 2; i >= 0; i--) {
      v[i] = math.min(
        v[i],
        math.sqrt(v[i + 1] * v[i + 1] + 2 * 7.8 * ds[i + 1]),
      );
    }
    if (closed) v[0] = math.min(v[0], v[n - 1]);
  }
  var len = 0.0, t = 0.0;
  for (var i = 1; i < n; i++) {
    len += ds[i];
    t += ds[i] / ((v[i] + v[i - 1]) / 2);
  }
  return (len, t);
}

String tileOf(double x, double z) {
  final c = ((x + plan.worldSize[0] / 2) / plan.tileSize).floor().clamp(
    0,
    plan.columns - 1,
  );
  final r = ((z + plan.worldSize[1] / 2) / plan.tileSize).floor().clamp(
    0,
    plan.rows - 1,
  );
  return '${c}_$r';
}

/// Rough triangles: what the exported samples cost today (Town streets).
const triStreet = {
  'highway': 190.0,
  'main': 130.0,
  'town': 130.0,
  'touge': 90.0,
  'ramp': 70.0,
};
const triBuilding = 900.0, triObject = 350.0, triLandTile = 18500.0;

class Report {
  final lines = <String>[];
  final problems = <String>[];
  final data = <String, Object>{};
  void say(String s) => lines.add(s);
}

Report check(Network net, Land land) {
  final r = Report();
  r.problems.addAll(net.problems);

  // Bends and slopes.
  r.say(
    'BENDS (grip ${designGrip}g)   street  radius  turn  holds km/h  wanted',
  );
  final bends = <Map<String, Object>>[];
  for (final st in net.streets.values) {
    final want = (st.data['corner']! as int).toDouble();
    var i = 0;
    while (i < st.pieces.length) {
      final p = st.pieces[i];
      if (!p.curve) {
        i++;
        continue;
      }
      var ang = p.angle, len = p.length;
      while (i + 1 < st.pieces.length &&
          st.pieces[i + 1].curve &&
          st.pieces[i + 1].radius == p.radius &&
          st.pieces[i + 1].angle.sign == p.angle.sign) {
        i++;
        ang += st.pieces[i].angle;
        len += st.pieces[i].length;
      }
      i++;
      final holds = gripSpeedKmh(p.radius);
      // How far along the road the driver sees across the inside of the
      // bend (clear to 2 m past the road's edge), and what stopping takes.
      final m = st.halfAll + 1.5;
      final sight = 2 * math.sqrt(2 * p.radius * m);
      final top = st.kind == 'highway' || st.kind == 'main' ? 150.0 : 80.0;
      final v = math.min(holds, top) / 3.6;
      final stop = v * 0.4 + v * v / (2 * 7.8);
      bends.add({
        'street': st.id,
        'radius': p.radius,
        'turn': ang.round(),
        'length': len.round(),
        'holdsKmh': holds.round(),
        'sight': sight.round(),
        'stop': stop.round(),
      });
      r.say(
        '  ${st.id.padRight(10)} ${p.radius.toStringAsFixed(0).padLeft(4)} m '
        '${ang.toStringAsFixed(0).padLeft(5)}°  ${holds.toStringAsFixed(0).padLeft(4)}'
        '   ${want.toStringAsFixed(0).padLeft(4)}   sees ${sight.toStringAsFixed(0)} m,'
        ' stops in ${stop.toStringAsFixed(0)} m${sight < stop ? '  short sight: chevron boards' : ''}',
      );
      if (holds < want) {
        r.problems.add(
          '${st.id}: a ${p.radius} m bend holds only '
          '${holds.toStringAsFixed(0)} km/h, wanted $want',
        );
      }
      if (p.radius > 250 || p.radius < 6) {
        r.problems.add('${st.id}: radius ${p.radius} outside 6..250');
      }
    }
    var steep = 0.0;
    for (final p in st.pieces) {
      steep = math.max(steep, (p.rise / p.length).abs());
    }
    if (steep > 0.12) {
      r.problems.add(
        '${st.id}: ${(steep * 100).toStringAsFixed(1)}% is over 12%',
      );
    }
    st.data['_steep'] = steep;
    final long = st.pieces.fold(0, (a, p) => a + (p.length / 100).ceil());
    if (long > 34) r.problems.add('${st.id}: $long pieces');
    st.data['_pieces'] = long;
  }
  r.data['bends'] = bends;

  // Crests: where the road falls away.
  r.say('CRESTS   street at  change  air at 50 / 80 km/h');
  final crests = <Map<String, Object>>[];
  for (final st in net.streets.values) {
    for (var i = 1; i < st.pieces.length; i++) {
      final a = st.pieces[i - 1], b = st.pieces[i];
      final d = b.rise / b.length - a.rise / a.length;
      if (d > -0.05) continue;
      final p = st.at(b.s0);
      double air(double kmh) => 2 * kmh / 3.6 * -d / gravity;
      crests.add({
        'street': st.id,
        'at': [p.x.round(), p.z.round()],
        'change': (d * 100).round(),
        'air50': double.parse(air(50).toStringAsFixed(2)),
        'air80': double.parse(air(80).toStringAsFixed(2)),
      });
      r.say(
        '  ${st.id.padRight(10)} (${p.x.round()}, ${p.z.round()})  '
        '${(d * 100).toStringAsFixed(0)}%   ${air(50).toStringAsFixed(2)} s '
        '(${(air(50) * 50 / 3.6).toStringAsFixed(0)} m) / ${air(80).toStringAsFixed(2)} s '
        '(${(air(80) * 80 / 3.6).toStringAsFixed(0)} m)',
      );
    }
  }
  r.data['crests'] = crests;

  // Crossings.
  r.say('CROSSINGS');
  final ids = net.streets.keys.toList();
  final crossings = <Map<String, Object>>[];
  for (var a = 0; a < ids.length; a++) {
    for (var b = a + 1; b < ids.length; b++) {
      final sa = net.streets[ids[a]]!, sb = net.streets[ids[b]]!;
      for (var i = 0; i < sa.pts.length - 1; i++) {
        final p = sa.pts[i], q = sa.pts[i + 1];
        for (var j = 0; j < sb.pts.length - 1; j++) {
          final u = sb.pts[j], w = sb.pts[j + 1];
          if ((p.x - u.x).abs() > 5 || (p.z - u.z).abs() > 5) continue;
          final d1x = q.x - p.x, d1z = q.z - p.z;
          final d2x = w.x - u.x, d2z = w.z - u.z;
          final den = d1x * d2z - d1z * d2x;
          if (den.abs() < 1e-9) continue;
          final t = ((u.x - p.x) * d2z - (u.z - p.z) * d2x) / den;
          final s = ((u.x - p.x) * d1z - (u.z - p.z) * d1x) / den;
          if (t < 0 || t >= 1 || s < 0 || s >= 1) continue;
          final gap = (p.y - u.y).abs();
          final upper = p.y > u.y ? sa : sb;
          final lower = p.y > u.y ? sb : sa;
          final us = p.y > u.y ? p.s : u.s, ls = p.y > u.y ? u.s : p.s;
          String kind;
          if (gap < 0.45) {
            kind = 'junction';
          } else if (gap >= 4.5 &&
              (upper.spanAt(us) == 'bridge' || lower.spanAt(ls) == 'tunnel')) {
            kind = lower.spanAt(ls) == 'tunnel' ? 'over the tunnel' : 'bridge';
          } else {
            kind = 'PROBLEM';
            r.problems.add(
              '${sa.id} and ${sb.id} cross at '
              '(${p.x.round()}, ${p.z.round()}) ${gap.toStringAsFixed(1)} m apart in height',
            );
          }
          crossings.add({
            'streets': [sa.id, sb.id],
            'at': [p.x.round(), p.z.round()],
            'gap': double.parse(gap.toStringAsFixed(1)),
            'kind': kind,
          });
          r.say(
            '  ${sa.id} x ${sb.id} at (${p.x.round()}, ${p.z.round()}): '
            '$kind, ${gap.toStringAsFixed(1)} m',
          );
        }
      }
    }
  }
  r.data['crossings'] = crossings;

  // Streets side by side that are not meant to touch.
  for (var a = 0; a < ids.length; a++) {
    for (var b = a + 1; b < ids.length; b++) {
      final sa = net.streets[ids[a]]!, sb = net.streets[ids[b]]!;
      var worst = 1e9;
      Pt? where;
      for (final p in sa.pts) {
        if (p.s < 45 || p.s > sa.length - 45) continue;
        final (s, d) = sb.nearest(p.x, p.z);
        if (s < 45 || s > sb.length - 45) continue;
        final q = sb.at(s);
        if ((q.y - p.y).abs() > 4.5) continue;
        final clear = d - sa.halfAll - sb.halfAll;
        if (clear < worst) {
          worst = clear;
          where = p;
        }
      }
      if (worst < 1.0 &&
          !crossings.any(
            (c) =>
                (c['streets']! as List).contains(sa.id) &&
                (c['streets']! as List).contains(sb.id) &&
                math.sqrt(
                      math.pow(((c['at']! as List)[0] as int) - where!.x, 2) +
                          math.pow(((c['at']! as List)[1] as int) - where.z, 2),
                    ) <
                    40,
          )) {
        r.problems.add(
          '${sa.id} and ${sb.id} run ${worst.toStringAsFixed(1)} m '
          'apart at (${where!.x.round()}, ${where.z.round()})',
        );
      }
    }
  }

  // Water, the tunnel's cover, cut and fill.
  var lowest = 1e9;
  r.say('LAND UNDER THE STREETS   street  deepest cut  highest fill');
  for (final st in net.streets.values) {
    var cut = 0.0, fill = 0.0, cover = 1e9;
    for (final p in st.pts) {
      final sp = st.spanAt(p.s);
      final nat = naturalHeight(p.x, p.z);
      if (sp == 'tunnel') {
        if (p.s > st.spans.firstWhere((e) => e.$1 == 'tunnel').$3 + 20 &&
            p.s < st.spans.firstWhere((e) => e.$1 == 'tunnel').$4 - 20) {
          cover = math.min(cover, nat - p.y);
        }
        continue;
      }
      lowest = math.min(lowest, p.y);
      if (p.y < 2.5) {
        r.problems.add(
          '${st.id}: ${p.y.toStringAsFixed(1)} m at '
          '(${p.x.round()}, ${p.z.round()}) is too near the sea',
        );
        break;
      }
      if (sp == 'bridge') continue;
      // (The cuttings at a tunnel's mouths are meant to be deep.)
      if (st.spans.any(
        (e) => e.$1 == 'tunnel' && p.s > e.$3 - 50 && p.s < e.$4 + 50,
      )) {
        continue;
      }
      cut = math.max(cut, nat - p.y);
      if (p.y - nat > fill) {
        fill = p.y - nat;
        st.data['_fillAt'] = '(${p.x.round()}, ${p.z.round()})';
      }
    }
    r.say(
      '  ${st.id.padRight(10)} ${cut.toStringAsFixed(1).padLeft(5)} m '
      '${fill.toStringAsFixed(1).padLeft(5)} m'
      ' ${st.data['_fillAt'] ?? ''}'
      '${cover < 1e8 ? '   tunnel cover at least ${cover.toStringAsFixed(1)} m' : ''}',
    );
    st.data['_cut'] = cut;
    st.data['_fill'] = fill;
    if (cover < 1e8) {
      r.data['tunnelCover'] = double.parse(cover.toStringAsFixed(1));
      if (cover < 6) {
        r.problems.add(
          '${st.id}: only ${cover.toStringAsFixed(1)} m over the tunnel',
        );
      }
    }
    if (cut > 4 || fill > 4) {
      r.problems.add(
        '${st.id}: cut ${cut.toStringAsFixed(1)} / fill '
        '${fill.toStringAsFixed(1)} m is a lot',
      );
    }
  }
  r.data['lowestRoad'] = double.parse(lowest.toStringAsFixed(1));
  var hi = -1e9, lo = 1e9;
  for (final v in land.h) {
    hi = math.max(hi, v);
    lo = math.min(lo, v);
  }
  r.data['heights'] = [
    double.parse(lo.toStringAsFixed(1)),
    double.parse(hi.toStringAsFixed(1)),
  ];

  // Lengths.
  final byKind = <String, double>{};
  final tiles = <String, Map<String, double>>{};
  Map<String, double> tile(String id) => tiles[id] ??= {
    'road': 0,
    'buildings': 0,
    'objects': 0,
    'triangles': triLandTile,
  };
  for (final st in net.streets.values) {
    byKind[st.kind] = (byKind[st.kind] ?? 0) + st.length;
    for (final p in st.pts.skip(1)) {
      final t = tile(tileOf(p.x, p.z));
      t['road'] = t['road']! + 2;
      t['triangles'] = t['triangles']! + 2 * triStreet[st.kind]!;
    }
  }
  for (final ring in net.rings.values) {
    final at = (ring['at']! as List).cast<double>();
    final t = tile(tileOf(at[0], at[1]));
    t['road'] = t['road']! + 88;
    t['triangles'] = t['triangles']! + 88 * 130;
    byKind['roundabout'] = (byKind['roundabout'] ?? 0) + 88;
  }
  for (final b in dress.buildings) {
    final x = b[3] as double, z = b[4] as double;
    final w = b[5] as double, d = b[6] as double;
    final t = tile(tileOf(x, z));
    t['buildings'] = t['buildings']! + 1;
    t['triangles'] = t['triangles']! + triBuilding;
    if (tileOf(x - w / 2, z - d / 2) != tileOf(x + w / 2, z + d / 2)) {
      r.problems.add('${b[0]} straddles a tile line');
    }
    // Nothing built on a road.
    for (final st in net.streets.values) {
      for (final c in [
        [x - w / 2, z - d / 2],
        [x + w / 2, z - d / 2],
        [x - w / 2, z + d / 2],
        [x + w / 2, z + d / 2],
        [x, z],
      ]) {
        final (s, dist) = st.nearest(c[0], c[1]);
        if (st.spanAt(s) != null) continue;
        if (dist < st.halfAll + 0.3) {
          r.problems.add(
            '${b[0]} stands on ${st.id} '
            '(${(st.halfAll - dist).toStringAsFixed(1)} m in)',
          );
          break;
        }
      }
    }
    for (final ring in net.rings.values) {
      final at = (ring['at']! as List).cast<double>();
      final dx = math.max((x - at[0]).abs() - w / 2, 0),
          dz = math.max((z - at[1]).abs() - d / 2, 0);
      if (math.sqrt(dx * dx + dz * dz) <
          14 + 2.25 + (ring['walk']! as double)) {
        r.problems.add('${b[0]} stands on the ${ring['id']} ring');
      }
    }
  }
  for (final o in dress.objects) {
    final t = tile(tileOf(o[3] as double, o[4] as double));
    t['objects'] = t['objects']! + 1;
    t['triangles'] = t['triangles']! + triObject;
  }
  // Things set out by rule: counted where they go.
  for (final rule in dress.rules) {
    if (rule['rule'] == 'scatter') {
      final n = (rule['count']! as int).toDouble();
      List<double> c;
      if (rule['round'] != null) {
        c = (rule['round']! as List).cast<double>();
      } else {
        final o =
            (plan.areas.firstWhere((a) => a['id'] == rule['area'])['outline']!
                as List);
        c = [
          o.fold(0.0, (a, p) => a + ((p as List)[0] as double)) / o.length,
          o.fold(0.0, (a, p) => a + ((p as List)[1] as double)) / o.length,
        ];
      }
      final t = tile(tileOf(c[0], c[1]));
      t['objects'] = t['objects']! + n;
      t['triangles'] = t['triangles']! + n * triObject;
    } else if (rule['street'] != null) {
      final st = net.streets[rule['street']]!;
      var sa = 0.0, sb = st.length;
      if (rule['from'] != null) {
        final a = (rule['from']! as List).cast<double>(),
            b = (rule['to']! as List).cast<double>();
        sa = st.nearest(a[0], a[1]).$1;
        sb = st.nearest(b[0], b[1]).$1;
      }
      final gap = (rule['gap']! as int).toDouble();
      final sides = rule['side'] == 'both' ? 2 : 1;
      // A railing is one long thing, not a model every 2 m.
      final each = gap <= 2 ? 40.0 : triObject;
      for (var s = math.min(sa, sb); s < math.max(sa, sb); s += gap) {
        final p = st.at(s);
        final t = tile(tileOf(p.x, p.z));
        t['objects'] = t['objects']! + sides;
        t['triangles'] = t['triangles']! + sides * each;
      }
    }
  }
  // Tree and rock walls: about 60 triangles a metre.
  for (final l in plan.linings) {
    final st = net.streets[l['street']]!;
    final a = (l['from']! as List).cast<double>(),
        b = (l['to']! as List).cast<double>();
    final sa = st.nearest(a[0], a[1]).$1, sb = st.nearest(b[0], b[1]).$1;
    final sides = l['side'] == 'both' ? 2 : 1;
    for (var s = math.min(sa, sb); s < math.max(sa, sb); s += 2) {
      final p = st.at(s);
      final t = tile(tileOf(p.x, p.z));
      t['triangles'] = t['triangles']! + sides * 2 * 60;
    }
  }
  r.say('LENGTHS');
  var paved = 0.0;
  for (final e in byKind.entries) {
    r.say('  ${e.key.padRight(11)} ${e.value.toStringAsFixed(0).padLeft(5)} m');
    paved += e.value;
  }
  r.say('  all paved   ${paved.toStringAsFixed(0).padLeft(5)} m');
  var dirt = 0.0;
  for (final p in plan.paths) {
    final pts = p['points']! as List;
    for (var i = 1; i < pts.length; i++) {
      final a = (pts[i - 1] as List).cast<double>(),
          b = (pts[i] as List).cast<double>();
      dirt += math.sqrt(math.pow(b[0] - a[0], 2) + math.pow(b[1] - a[1], 2));
    }
  }
  r.say('  paths       ${dirt.toStringAsFixed(0).padLeft(5)} m');
  r.data['lengths'] = {
    for (final e in byKind.entries) e.key: e.value.round(),
    'paved': paved.round(),
    'paths': dirt.round(),
  };
  if (paved > 3200) r.problems.add('over 3.2 km of road: ${paved.round()} m');

  r.say('TILES   road m  buildings  objects  triangles (rough)');
  final tileOut = <String, Object>{};
  for (var row = 0; row < plan.rows; row++) {
    for (var col = 0; col < plan.columns; col++) {
      final t = tile('${col}_$row');
      // All sea: little land to draw.
      final cx = -plan.worldSize[0] / 2 + (col + 0.5) * plan.tileSize,
          cz = -plan.worldSize[1] / 2 + (row + 0.5) * plan.tileSize;
      var wet = 0;
      for (var i = 0; i < 16; i++) {
        final x = cx + (i % 4 - 1.5) * 24, z = cz + (i ~/ 4 - 1.5) * 24;
        if (inland(x, z) <= 0) wet++;
      }
      t['triangles'] = t['triangles']! - triLandTile * 0.8 * wet / 16;
      r.say(
        '  ${col}_$row  ${t['road']!.toStringAsFixed(0).padLeft(5)} '
        '${t['buildings']!.toStringAsFixed(0).padLeft(6)} '
        '${t['objects']!.toStringAsFixed(0).padLeft(8)} '
        '${t['triangles']!.toStringAsFixed(0).padLeft(9)}',
      );
      tileOut['${col}_$row'] = {
        'road': t['road']!.round(),
        'buildings': t['buildings']!.round(),
        'objects': t['objects']!.round(),
        'triangles': (t['triangles']! / 1000).round() * 1000,
      };
      if (t['triangles']! > 100000) {
        r.problems.add(
          'tile ${col}_$row: about ${t['triangles']!.round()} triangles',
        );
      }
    }
  }
  r.data['tiles'] = tileOut;

  r.say('LOOPS   length   by day (speed limits)   raced (150 km/h car)');
  final loopOut = <Map<String, Object>>[];
  for (final l in loops) {
    final line = loopLine(net, l);
    final closed = l['closed']! as bool;
    final (len, fast) = drive(line, 150, closed: closed);
    final (_, day) = drive(line, 60, closed: closed);
    r.say(
      '  ${(l['name']! as String).padRight(24)} ${len.toStringAsFixed(0).padLeft(5)} m'
      '   ${day.toStringAsFixed(0).padLeft(4)} s   ${fast.toStringAsFixed(0).padLeft(4)} s',
    );
    loopOut.add({
      'id': l['id']!,
      'name': l['name']!,
      'fun': l['fun']!,
      'closed': closed,
      'length': len.round(),
      'daySeconds': day.round(),
      'raceSeconds': fast.round(),
      'run': l['run']!,
    });
  }
  r.data['loops'] = loopOut;
  return r;
}
