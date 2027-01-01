// A race track's own data beside its folder (<id>.track.json): its line,
// width, start, finish, checkpoints, grid, places to put a car back, jumps
// and named corners, in the words of the creators' Track kit
// (EXPORTS.md, Track kit: an area's `extras.tracks`), so the game reads it
// with the reader it has (lib/src/world/tracks.dart). Metres from the start
// line, points in the world's metres. Its street is an ordinary road, so
// the kit's own `tracks` entry has only the start (and finish) line.
library;

import 'dart:math' as math;

import 'land.dart';
import 'race_driver.dart';
import 'road_line.dart';
import 'to_design.dart';

double _r(double v, [double by = 1000]) => (v * by).round() / by;
List<double> _p(double x, double y, double z) => [_r(x), _r(y), _r(z)];

Map<String, Object?> raceData(BuiltTrack b, WorldPlan plan) {
  final t = b.track, closed = t.line.closed;
  final road = b.points(1);
  final whole = road.last.s;
  final from = t.start, to = closed ? t.start + whole : t.finish;
  final length = to - from;

  /// The road's middle [s] metres past the start line, and its way there.
  (RoadPoint, double, double) at(double s) {
    var k = from + s;
    if (closed) k %= whole;
    k = k.clamp(0.0, whole);
    final f = k / whole * (road.length - 1);
    final i = math.min(f.floor(), road.length - 2), u = f - i;
    final a = road[i], c = road[i + 1];
    final dx = c.x - a.x, dz = c.z - a.z;
    final l = math.sqrt(dx * dx + dz * dz);
    double mix(double p, double q) => p + (q - p) * u;
    return (
      (x: mix(a.x, c.x), y: mix(a.y, c.y), z: mix(a.z, c.z), s: k),
      dx / l,
      dz / l,
    );
  }

  /// [o] metres right of the middle there.
  List<double> across(double s, double o) {
    final (p, fx, fz) = at(s);
    return _p(p.x - fz * o, p.y + b.tilt(p.s, o), p.z + fx * o);
  }

  Map<String, Object?> spot(double s, [double o = 0]) {
    final (_, fx, fz) = at(s);
    return {
      's': _r(closed ? s % length : s),
      'position': across(s, o),
      'forward': [_r(fx, 1e4), 0, _r(fz, 1e4)],
      'yaw': _r((math.atan2(fx, fz) * 180 / math.pi + 360) % 360),
    };
  }

  Map<String, Object?> gate(double s) {
    final (p, fx, fz) = at(s);
    return {
      's': _r(s),
      'centre': _p(p.x, p.y, p.z),
      'left': across(s, -t.width / 2),
      'right': across(s, t.width / 2),
      'forward': [_r(fx, 1e4), 0, _r(fz, 1e4)],
    };
  }

  /// [s] of the road, from the start line.
  double mine(double s) => closed ? (s - from + whole) % whole : s - from;

  final jumps = <(double, double, double)>[
    for (final m in t.line.marks.where((m) => m.kind == 'lip'))
      (
        mine(t.line.marks.lastWhere((k) => k.kind == 'jump' && k.s < m.s).s),
        mine(m.s),
        mine(
          t.line.pieces
              .firstWhere(
                (p) => p.s >= m.s + 1 && p.grade > -0.11,
                orElse: () => t.line.pieces.last,
              )
              .s,
        ),
      ),
  ];
  // The line a computer driver takes: the road's own, cut from start to
  // finish.
  final race = RaceLine(road, t.width / 2 - 2.2, loop: closed);
  final racing = <List<double>>[];
  for (var s = 0.0; s < length - (closed ? 1 : 0); s += 2) {
    final k = closed ? (from + s) % whole : from + s;
    final p = race.points[k.round() % race.points.length];
    racing.add(_p(p.x, p.y, p.z));
  }
  // (A loop's points go round without the first again; a run's end on its
  // finish.)
  final n = (length / 2).round();
  final gates = (length / 100).round();
  return {
    'id': t.id,
    'name': t.name,
    'closed': closed,
    'laps': closed ? 3 : 1,
    'length': _r(length),
    'width': t.width,
    'start': gate(0),
    'finish': gate(closed ? 0 : length),
    'grid': [
      for (var k = 0; k < 8; k++)
        if (closed || from - 3 - k * 3 > 2.5)
          {
            'slot': k,
            ...spot(
              -3.0 - k * 3,
              (k.isEven ? -1 : 1) * math.min(t.width / 4, 2.2),
            ),
          },
    ],
    'checkpoints': [
      for (var k = 0; k <= gates - (closed ? 1 : 0); k++)
        {'index': k, ...gate(length * k / gates), 'width': t.width},
    ],
    'centreLine': {
      'spacing': 2,
      'points': [
        for (var k = 0; k < n + (closed ? 0 : 1); k++)
          across(length * k / n, 0),
      ],
    },
    'racingLine': {'spacing': 2, 'points': racing},
    'respawns': [
      for (final (i, s) in [
        for (var s = 0.0; s < length; s += 12)
          if (!jumps.any((j) => s > j.$1 - 25 && s < j.$3)) s,
      ].indexed)
        {'index': i, ...spot(s)},
    ],
    'rampZones': [
      for (final (a, lip, c) in jumps)
        {
          'kind': 'jump',
          'from': _r(a),
          'to': _r(c),
          'lipAt': _r(lip),
          'lip': across(lip, 0),
        },
    ],
    'barriers': const <Object>[],
    'corners': [
      for (final c in t.line.corners)
        {'name': c.name, 'from': _r(mine(c.from)), 'to': _r(mine(c.to))},
    ],
    'forks': [
      for (final (road, s, right) in _forks(b, plan))
        {'road': road, 'at': _r(mine(s)), 'side': right ? 'right' : 'left'},
    ],
  };
}

/// The plan's other roads that end on this one in the whole world: which,
/// where along it, on its right or left.
List<(String, double, bool)> _forks(BuiltTrack b, WorldPlan plan) {
  final t = b.track, line = t.line;
  // Every other road of the plan that ends on this one.
  final forks = <(String, double, bool)>[];
  final mine = plan.race(t.race);
  for (final r in (plan.json['roads']! as List).cast<Map>()) {
    if (mine.contains(r['id'])) continue;
    for (final g in (r['gates']! as Map).keys.cast<String>()) {
      if (g.contains('@') &&
          !(r['from'] == g) &&
          !'${r['sequence']}'.contains(g)) {
        continue;
      }
      final (gx, gz, _, _) = plan.gate(g);
      var best = 28.0, at = -1.0;
      for (var s = 0.0; s < line.length; s += 3) {
        final (x, z, h) = line.at(s);
        final (wx, wz, _) = plan.place(t.frame, x, z, h);
        final d = math.sqrt((wx - gx) * (wx - gx) + (wz - gz) * (wz - gz));
        if (d < best) {
          best = d;
          at = s;
        }
      }
      if (at < 0) continue;
      // (Which side: where the road is 40 m on from there.)
      final l = plan.line(r['id'] as String);
      final gs = ((r['gates'] as Map)[g] as num).toDouble();
      final (ox, oz, _) = l.at(gs + 40 < l.length ? gs + 40 : gs - 40);
      final (x, z, h) = line.at(at);
      final (wx, wz, wh) = plan.place(t.frame, x, z, h);
      final a = wh * math.pi / 180;
      final side = (ox - wx) * math.cos(a) + (oz - wz) * math.sin(a);
      forks.add((r['id'] as String, at, side > 0));
    }
  }
  return forks..sort((a, b) => a.$2.compareTo(b.$2));
}
