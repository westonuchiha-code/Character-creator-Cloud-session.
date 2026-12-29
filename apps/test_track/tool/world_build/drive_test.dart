// Drives the tracks with the game's own physics and says what each corner
// does, the jumps, and where a car lands that goes over the edge.
//
//   flutter test tool/world_build/drive_test.dart \
//     [--dart-define=EXPORTS=<build_test's OUT>] (none: the kit's own land, unexported)
//     [--dart-define=TRACKS=..] [--dart-define=CARS=..]
//     [--dart-define=PLUNGES=true]
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart' show streetNetOf;
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/driving_sim.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/area.dart';
import 'package:test_track/src/world/world.dart';

import '../../test/support/exports.dart';
import 'race_driver.dart';
import 'race_tracks.dart';
import 'to_design.dart';

const _exports = String.fromEnvironment('EXPORTS');
const _only = String.fromEnvironment('TRACKS');
const _cars = String.fromEnvironment(
  'CARS',
  defaultValue: 'car_keiVan,car_hotHatch,car_roadster',
);
const _plunges = bool.fromEnvironment('PLUNGES', defaultValue: true);
const _detail = String.fromEnvironment('DETAIL', defaultValue: 'car_hotHatch');

// ignore: avoid_print
void say(String s) => print(s);
String f(double v, [int d = 0]) => v.toStringAsFixed(d);

DriveGround _ground(BuiltTrack b, {required bool rails}) {
  if (_exports.isEmpty) {
    final g = DraftGround(b, rails: rails);
    if (rails) {
      say(
        ' rail ${g.railed(false)} m left, ${g.railed(true)} m right; rock '
        '${g.faced(false)} m left, ${g.faced(true)} m right',
      );
    }
    return g;
  }
  final id = '${b.track.id}${rails ? '' : '_open'}';
  final t = Stopwatch()..start();
  final area = Area.read(id, File('$_exports/$id.glb').readAsBytesSync());
  say('$id.glb read in ${f(t.elapsedMilliseconds / 1000, 1)} s');
  return World.single(area);
}

class _Air {
  double from = 0, time = 0, high = 0, drop = 0, length = 0, hit = 0;
}

void _race(
  BuiltTrack b,
  DriveGround ground,
  String id, {
  bool back = false,
  bool drifts = true,
  double driftFrom = 1 / 70,
}) {
  final t = b.track;
  var road = b.points(1);
  final length = streetNetOf(b.design).length(0);
  if (back) {
    road = [
      for (final p in road.reversed) (x: p.x, y: p.y, z: p.z, s: length - p.s),
    ];
  }
  final line = RaceLine(road, t.width / 2 - 2.2, loop: t.line.closed);
  final sim = DrivingSim(ground);
  final c = sim.addCar(car(id));
  final d = RaceDriver(line, c, drifts: drifts, driftFrom: driftFrom);
  final p0 = line.points[0], p1 = line.points[3];
  c.placeOn(
    ground,
    p0.x,
    p0.z,
    math.atan2(p1.x - p0.x, p1.z - p0.z),
    below: p0.y + 1,
  );
  final corners = [
    for (final k in t.line.corners)
      back
          ? (name: k.name, from: length - k.to, to: length - k.from)
          : (name: k.name, from: k.from, to: k.to),
  ]..sort((a, b) => a.from.compareTo(b.from));
  final into = <String, double>{}, out = <String, double>{};
  final least = <String, double>{}, wide = <String, double>{};
  final slid = <String, double>{}, all = <String, double>{};
  final angle = <String, double>{}, lost = <String, int>{};
  final airs = <_Air>[];
  _Air? air;
  var from = Vec3.zero, time = 0.0, top = 0.0, first = 0.0, lapAt = 0.0;
  var rails = 0, hard = 0.0, bottom = 0, offRoad = 0.0;
  final where = <String>{};
  final laps = t.line.closed ? 2 : 1;
  final n = line.points.length;
  const dt = 1 / 120;
  var wasSpin = false, stuck = 0.0;
  while (time < 400 && d.passed < n * laps - (t.line.closed ? 0 : 6)) {
    c.controls = d.drive(c, dt);
    final fall = c.velocity;
    sim.step();
    time += dt;
    final v = c.velocity.length;
    top = math.max(top, v);
    stuck = v < 1.5 && time > 3 ? stuck + dt : 0;
    if (stuck > 3) {
      say('   STUCK at ${f(line.s[d.index])} m');
      break;
    }
    if (t.line.closed && lapAt == 0 && d.passed >= n) {
      lapAt = time;
      first = time;
    }
    final s = line.s[d.index];
    final m = line.middle[d.index];
    final o = c.origin;
    final off = math.sqrt(
      (o.x - m.x) * (o.x - m.x) + (o.z - m.z) * (o.z - m.z),
    );
    if (off > t.width / 2) {
      offRoad += dt;
      where.add('${(s / 10).round() * 10}');
    }
    for (final i in c.impacts) {
      if (i.speed < 1) continue;
      if (i.kind == null) {
        bottom++;
      } else {
        rails++;
        hard = math.max(hard, i.speed);
        where.add(
          '${i.kind!.name} ${i.kind!.name == 'rail' ? '' : i.source} ${(s / 10).round() * 10}',
        );
      }
    }
    // The last lap counts (it comes to the first bend at speed).
    if (d.passed >= n * (laps - 1)) {
      for (final k in corners) {
        if (s < k.from || s > k.to) continue;
        final q = k.name;
        into[q] ??= v;
        out[q] = v;
        least[q] = math.min(least[q] ?? 99, v);
        wide[q] = math.max(wide[q] ?? 0, off);
        all[q] = (all[q] ?? 0) + dt;
        if (c.drifting) slid[q] = (slid[q] ?? 0) + dt;
        angle[q] = math.max(angle[q] ?? 0, c.slideAngle.abs());
        final spin = c.slideAngle.abs() > 1.2;
        if (spin && !wasSpin) lost[q] = (lost[q] ?? 0) + 1;
        wasSpin = spin;
      }
    }
    if (c.airborne) {
      if (air == null) {
        air = _Air()..from = s;
        from = o;
      }
      air.time += dt;
      air.high = math.max(air.high, o.y - from.y);
      air.drop = from.y - o.y;
      air.length = math.sqrt(
        (o.x - from.x) * (o.x - from.x) + (o.z - from.z) * (o.z - from.z),
      );
    } else if (air != null) {
      final g = GroundHit();
      if (ground.surfaceBelow(o.x, o.z, o.y + 0.6, g)) {
        air.hit = -(fall.x * g.nx + fall.y * g.ny + fall.z * g.nz);
      }
      if (air.time > 0.2) airs.add(air);
      air = null;
    }
  }
  final lap = t.line.closed ? time - first : time;
  say(
    '${t.name} ${back ? 'back ' : 'there'} ${c.spec.name.padRight(14)}'
    '${drifts ? '' : ' (no drifting)'} ${f(lap, 1)} s, top ${f(top * 3.6)} km/h'
    '${t.line.closed ? ' (from standing ${f(first, 1)} s)' : ''}; '
    'walls hit $rails (hardest ${f(hard, 1)} m/s), body on the ground '
    '$bottom, off the road ${f(offRoad, 1)} s ${where.take(14).join(' ')}',
  );
  if (id == _detail || airs.isNotEmpty) {
    for (final a in airs.skip(math.max(0, airs.length - 6))) {
      say(
        '   air at ${f(a.from)} m: ${f(a.time, 2)} s, ${f(a.length, 1)} m '
        'long, up ${f(a.high, 1)}, down ${f(a.drop, 1)}, lands at '
        '${f(a.hit, 1)} m/s into the road',
      );
    }
  }
  if (id != _detail) return;
  for (final k in corners) {
    final q = k.name;
    if (!into.containsKey(q)) continue;
    say(
      '   ${q.padRight(18)} in ${f(into[q]! * 3.6).padLeft(3)}  '
      'least ${f(least[q]! * 3.6).padLeft(3)}  '
      'out ${f(out[q]! * 3.6).padLeft(3)} km/h  ${f(all[q]!, 1)} s, '
      'sliding ${f((slid[q] ?? 0) / all[q]! * 100).padLeft(3)}%, '
      'angle ${f(angle[q]! * 57.3).padLeft(2)}, '
      '${f(wide[q]!, 1)} m off the middle'
      '${lost[q] == null ? '' : ', SPUN ${lost[q]}'}',
    );
  }
}

/// Off the edge at [s], [turn] degrees across the road toward its low side.
void _plunge(BuiltTrack b, DriveGround ground, String id, double s, double v) {
  final road = b.points(1);
  final i = road.indexWhere((p) => p.s >= s);
  final p = road[i], q = road[i + 2];
  final way = Vec3(q.x - p.x, 0, q.z - p.z).normalized();
  // The low side: lower ground 12 m past the edge.
  double low(double side) {
    final h = GroundHit();
    final o = (b.track.width / 2 + 12) * side;
    return ground.surfaceBelow(p.x - way.z * o, p.z + way.x * o, 1e9, h)
        ? h.y
        : 1e9;
  }

  final side = low(1) < low(-1) ? 1.0 : -1.0;
  for (final degrees in [30.0, 60.0]) {
    final a = degrees * math.pi / 180;
    final dir =
        way * math.cos(a) + Vec3(-way.z * side, 0, way.x * side) * math.sin(a);
    final sim = DrivingSim(ground);
    final c = sim.addCar(car(id));
    c.placeOn(ground, p.x, p.z, math.atan2(dir.x, dir.z), below: p.y + 1);
    for (var k = 0; k < 30; k++) {
      sim.step();
    }
    c.velocity = dir * v;
    final hits = <String>[];
    var flying = 0.0, start = c.origin.y, least = 1.0;
    double? road2;
    var t = 0.0, worst = 0.0;
    double? edge;
    for (; t < 14; t += 1 / 120) {
      c.controls = CarControls(throttle: t < 1 ? 0.5 : 0.2);
      final before = c.velocity;
      sim.step();
      final o = c.origin;
      least = math.min(least, c.up.y);
      if (c.airborne) {
        if (flying == 0) start = o.y;
        flying += 1 / 120;
      } else {
        if (flying > 0.25) {
          final h = GroundHit();
          final ok = ground.surfaceBelow(o.x, o.z, o.y + 0.8, h);
          final into = ok
              ? -(before.x * h.nx + before.y * h.ny + before.z * h.nz)
              : 0.0;
          worst = math.max(worst, into);
          hits.add(
            '${f(flying, 1)} s fall of ${f(start - o.y, 1)} m, lands at '
            '${f(into, 1)} m/s on ${ok ? h.surface.finish : '?'}',
          );
        }
        flying = 0;
      }
      edge ??= (o - Vec3(p.x, p.y, p.z)).length > b.track.width / 2 ? t : null;
      if (road2 == null) {
        for (final r in road) {
          if ((r.s - s).abs() < 60) continue;
          if ((r.x - o.x).abs() < b.track.width / 2 &&
              (r.z - o.z).abs() < b.track.width / 2 &&
              (r.y - o.y).abs() < 1.5 &&
              (r.x - o.x) * (r.x - o.x) + (r.z - o.z) * (r.z - o.z) <
                  b.track.width * b.track.width / 4) {
            road2 = t;
            hits.add(
              'ON THE ROAD at ${f(r.s)} m (${f(r.s - s)} m further on) after '
              '${f(t, 1)} s, ${f(c.velocity.length * 3.6)} km/h, '
              '${c.up.y > 0.7 ? 'upright' : 'on its side'}',
            );
            break;
          }
        }
      }
      if (road2 != null && t > road2 + 1.5) break;
      if (o.y < p.y - 200) {
        hits.add('OUT OF THE AREA');
        break;
      }
      if (hits.isNotEmpty && flying == 0 && t > 8) break;
      if (t > 2 && c.velocity.length < 0.7) break;
    }
    say(
      '   off at ${f(s)} m (${f(p.y + b.track.base)} m up), ${f(v * 3.6)} km/h, '
      '${f(degrees)} deg: ${hits.join('; ')}'
      '${road2 == null ? '; ends ${f(p.y - c.origin.y, 1)} m down, ${c.up.y > 0.7 ? 'upright' : 'on its side'}, after ${f(t, 1)} s' : ''}'
      ' (leans to ${f(math.acos(least.clamp(-1.0, 1.0)) * 57.3)} deg)',
    );
  }
}

void main() {
  for (final make in [switchback, ridgeRun]) {
    final t = make();
    if (_only.isNotEmpty && !_only.split(',').contains(t.id)) continue;
    test(t.id, () {
      final b = buildTrack(t, things: false);
      final ground = _ground(b, rails: true);
      for (final back in [false, true]) {
        for (final id in _cars.split(',')) {
          _race(b, ground, id, back: back);
        }
      }
      if (t.id == 'switchback') {
        say(' Gripping the whole way:');
        for (final id in _cars.split(',')) {
          _race(b, ground, id, drifts: false);
        }
      }
      if (!_plunges) return;
      final open = _ground(b, rails: false);
      say(' Over the edge (no rail there):');
      for (final (s, v) in t.plunges) {
        _plunge(b, open, _detail, s, v);
      }
    }, timeout: const Timeout(Duration(minutes: 30)));
  }
}
