// Guardrails, bridge walls, concrete and fences that break (EXPORTS.md,
// Guardrails that break), on the exported areas.
import 'dart:convert';
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart' show Node;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart'
    show RoomDesign, exportRoomGlb, roomSamples;
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/scene/area_view.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/scene/rail_breaks.dart';
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/car_spec.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/tuning.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/area.dart';
import 'package:test_track/src/world/rails.dart';
import 'package:test_track/src/world/world.dart';

import 'support/exports.dart';

class _Endless extends DrivingTuning {
  const _Endless();
  @override
  double get railToughness => double.infinity;
}

class _Tough extends DrivingTuning {
  const _Tough();
  @override
  double get railToughness => 2;
}

/// Seconds a step.
const _dt = 1 / 120;

/// A car thrown at a rail: [car], set down [back] metres from [s] on the
/// road's side, going [speed] m/s at [angle] degrees to it (90: straight
/// at it), to meet it [at] (0..1) of its way along.
CarBody _aim(
  World w,
  RailSection s,
  CarSpec car,
  double speed, {
  double angle = 90,
  double at = 0.5,
  double back = 3,
  DrivingTuning tuning = const DrivingTuning(),
}) {
  final c = CarBody(car, tuning: tuning);
  final along = (s.to - s.from).normalized();
  final a = angle * math.pi / 180;
  final way = (along * math.cos(a) - s.front * math.sin(a)).normalized();
  final met = s.from + (s.to - s.from) * at;
  final from = met - way * (back / math.sin(a));
  final ok = c.placeOn(
    w,
    from.x,
    from.z,
    math.atan2(way.x, way.z),
    below: met.y + 1,
  );
  expect(ok, isTrue, reason: '${s.id}: no ground before it');
  c.velocity = Vec3(way.x, 0, way.z).normalized() * speed;
  return c;
}

/// How far [c] is out past [s]'s line (below 0: still on the road's side).
double _out(CarBody c, RailSection s) => -(c.origin - s.from).dot(s.front);

/// A section with nothing behind it and three of its run on either side.
RailSection _middleOf(Area a, String kind) {
  final byId = {for (final r in a.rails) r.id: r};
  // (A straight one where there is one.)
  final all = [...a.rails]
    ..sort((a, b) => a.line.length.compareTo(b.line.length));
  return all.firstWhere((r) {
    if (r.kind.name != kind || !r.open) return false;
    RailSection? p = r, n = r;
    for (var k = 0; k < 2; k++) {
      p = byId[p?.previous];
      n = byId[n?.next];
    }
    return p != null && n != null;
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  (World, RailBook) world(String id) {
    final a = area(id), book = RailBook();
    a.railBook = book;
    return (World.single(a), book);
  }

  test('every kind of rail is read, whole, and is a wall once', () {
    for (final id in areaIds) {
      final a = area(id);
      for (final r in a.rails) {
        expect(r.kind.stages, isNotEmpty);
        expect(r.count, greaterThan(0), reason: r.id);
      }
      // (No rail's line twice: the roads' own rails are the sections.)
      final rails = <String, int>{};
      a.forEachWall((ax, az, bx, bz, low, high, half, kind, source) {
        if (kind.name != 'rail') return;
        final key = [ax, az, bx, bz].map((v) => v.toStringAsFixed(1)).join(',');
        rails[key] = (rails[key] ?? 0) + 1;
      });
      expect(rails.values.every((n) => n == 1), isTrue, reason: id);
    }
    expect({
      for (final id in areaIds)
        for (final r in area(id).rails) r.kind.name,
    }, containsAll(['guardrail', 'parapet', 'concrete', 'fence']));
  });

  test('a light brush leaves it whole and holds the car', () {
    for (final (id, kind) in [
      ('town_streets', 'guardrail'),
      ('interchange', 'parapet'),
      ('track_circuit', 'concrete'),
    ]) {
      final (w, book) = world(id);
      final s = _middleOf(area(id), kind);
      for (final (speed, angle) in [(3.0, 90.0), (14.0, 14.0)]) {
        final c = _aim(w, s, car('car_hotHatch'), speed, angle: angle, back: 2);
        for (var i = 0; i < 150; i++) {
          c.step(_dt, w);
          expect(_out(c, s), lessThan(0.1), reason: '$kind at $speed m/s');
        }
        expect(book.states, isEmpty, reason: '$kind at $speed m/s, $angle deg');
      }
    }
  });

  test('a hard hit breaks that section only, and every car goes through', () {
    final lines = <String>[];
    for (final (id, kind) in [
      ('town_streets', 'guardrail'),
      ('interchange', 'parapet'),
      ('track_circuit', 'fence'),
    ]) {
      final (w, book) = world(id);
      final s = _middleOf(area(id), kind);
      for (final spec in allCars()) {
        book.clear();
        const speed = 17.0;
        final c = _aim(w, s, spec, speed);
        var hit = 0;
        var slowest = double.infinity;
        for (var i = 0; i < 90; i++) {
          c.step(_dt, w);
          hit += c.impacts.where((h) => h.through).length;
          final v = c.velocity;
          if (_out(c, s) < 2) {
            slowest = math.min(slowest, math.sqrt(v.x * v.x + v.z * v.z));
          }
        }
        final what = '$kind, ${spec.name}';
        expect(hit, 1, reason: what);
        expect(book.states.keys, [s.id], reason: what);
        expect(_out(c, s), greaterThan(4), reason: what);
        // (Some speed goes, never most of it.)
        expect(slowest, inInclusiveRange(speed * 0.6, speed * 0.98));
        lines.add('$what: ${slowest.toStringAsFixed(1)} of $speed m/s kept');
      }
    }
    // ignore: avoid_print
    print(lines.join('\n'));
  });

  test('off the bridge it falls to the road below', () {
    final (w, _) = world('interchange');
    final s = _middleOf(area('interchange'), 'parapet');
    expect(s.drop, greaterThan(3));
    final c = _aim(w, s, car('car_roadster'), 18);
    final from = c.origin.y;
    var low = from;
    for (var i = 0; i < 400; i++) {
      c.step(_dt, w);
      low = math.min(low, c.origin.y);
      expect(c.position.isFinite, isTrue);
    }
    expect(low, lessThan(from - 2));
    expect(c.wheelsOnGround, greaterThan(0));
  });

  test('never caught on the end beside a gap, at any speed or angle', () {
    var through = 0;
    for (final (id, kind) in [
      ('town_streets', 'guardrail'),
      ('interchange', 'parapet'),
      ('track_circuit', 'guardrail'),
    ]) {
      final (w, book) = world(id);
      final s = _middleOf(area(id), kind);
      for (final spec in [car('car_hotHatch'), car('car_keiTruck')]) {
        for (final speed in [16.0, 28.0, 45.0, 60.0]) {
          for (final angle in [25.0, 50.0, 90.0, 130.0]) {
            for (final at in [0.0, 0.3, 0.5, 0.95]) {
              book.clear();
              final c = _aim(
                w,
                s,
                spec,
                speed,
                angle: angle,
                at: at,
                back: 2.5,
              );
              var before = c.velocity;
              var broke = false;
              for (var i = 0; i < 60; i++) {
                c.step(_dt, w);
                broke |= c.impacts.any((h) => h.through);
                final lost =
                    Vec3(before.x, 0, before.z).length -
                    Vec3(c.velocity.x, 0, c.velocity.z).length;
                before = c.velocity;
                if (broke && _out(c, s) < 4) {
                  // (Two or three sections in one step at the most.)
                  expect(
                    lost,
                    lessThan(speed * 0.45),
                    reason:
                        '$kind ${spec.name} $speed m/s $angle deg at $at: '
                        'stopped dead, ${_out(c, s).toStringAsFixed(2)} m out',
                  );
                }
              }
              if (!broke) continue;
              through++;
              expect(
                _out(c, s),
                greaterThan(0.8),
                reason: '$kind ${spec.name} $speed m/s $angle deg at $at',
              );
            }
          }
        }
      }
    }
    // ignore: avoid_print
    print('$through ways through');
    expect(through, greaterThan(200));
  });

  test('a gap can be driven through again, and is no wall from behind', () {
    final (w, book) = world('town_streets');
    final s = _middleOf(area('town_streets'), 'guardrail');
    s.hit(100);
    expect(s.stops, isFalse);
    // Slowly, through the middle: no wall, nothing more breaks.
    final c = _aim(w, s, car('car_hotHatch'), 4);
    for (var i = 0; i < 240; i++) {
      c.controls = const CarControls(throttle: 0.5);
      c.step(_dt, w);
    }
    expect(_out(c, s), greaterThan(2));
    expect(book.states.keys, [s.id]);
  });

  test('concrete is pushed first, then comes loose', () {
    final (w, book) = world('track_circuit');
    final s = _middleOf(area('track_circuit'), 'concrete');
    final spec = car('car_hotHatch');
    final k = math.sqrt(850 / spec.massKg);
    var c = _aim(w, s, spec, 10 * k);
    for (var i = 0; i < 90; i++) {
      c.step(_dt, w);
    }
    expect(s.state.name, 'shifted');
    expect(s.stops, isTrue);
    expect(_out(c, s), lessThan(0));
    c = _aim(w, s, spec, 20 * k);
    for (var i = 0; i < 90; i++) {
      c.step(_dt, w);
    }
    expect(s.state.name, 'loose');
    expect(_out(c, s), greaterThan(2));
    expect(book.states, hasLength(1));
  });

  test('weight counts, and one setting says how tough rails are', () {
    final (w, book) = world('town_streets');
    final s = _middleOf(area('town_streets'), 'guardrail');
    // The least speed that takes each car through.
    double least(CarSpec spec, DrivingTuning t) {
      for (var v = 5.0; v < 40; v += 0.5) {
        book.clear();
        final c = _aim(w, s, spec, v, tuning: t);
        for (var i = 0; i < 90; i++) {
          c.step(_dt, w);
        }
        if (!s.stops) return v;
      }
      return double.infinity;
    }

    final cars = allCars()..sort((a, b) => a.massKg.compareTo(b.massKg));
    final light = least(cars.first, const DrivingTuning());
    final heavy = least(cars.last, const DrivingTuning());
    expect(light, greaterThan(heavy));
    expect(least(cars.last, const _Tough()), closeTo(heavy * 2, 1.5));
    book.clear();
    final c = _aim(w, s, cars.last, 60, tuning: const _Endless());
    for (var i = 0; i < 60; i++) {
      c.step(_dt, w);
      expect(_out(c, s), lessThan(0.1));
    }
    expect(book.states, isEmpty);
  });

  test('a viaduct: its barrier breaks, and its lamps go with it', () async {
    // (No sample area has one: the Interchange's bridge built as one.)
    final design = jsonDecode(
      jsonEncode(
        roomSamples.firstWhere((r) => r.name == 'Interchange').toJson(),
      ),
    ) as Map<String, Object?>;
    for (final s in (design['streets']! as List).cast<Map>()) {
      if (s['id'] == 'cross') {
        s['viaduct'] = {'barrierLamps': true, 'underLamps': true, 'lit': true};
      }
    }
    final bytes = exportRoomGlb(
      RoomDesign.fromJson(design)!,
      look: FacetLook.clean,
    );
    final view = await AreaView.build(
      await prepareArea(('viaduct', bytes)),
      const {},
    );
    final a = view.area, book = RailBook();
    a.railBook = book;
    final w = World.single(a);
    final s = a.rails.firstWhere(
      (r) =>
          r.kind.name == 'viaduct' &&
          r.open &&
          r.lamps.isNotEmpty &&
          r.previous != null &&
          r.next != null,
    );
    List<int> of(RailTriangles t) => [
      for (final n in view.rails!.nodes[t.node] ?? const <Node>[])
        ...n.mesh!.indices.sublist(t.first * 3, (t.first + t.count) * 3),
    ];
    final lamps = [
      for (final l in s.lamps)
        if (of(l).isNotEmpty) l,
    ];
    expect(lamps, isNotEmpty);
    expect(of(lamps.first).toSet().length, greaterThan(3));
    final c = _aim(w, s, car('car_hotHatch'), 22);
    for (var i = 0; i < 90; i++) {
      c.step(_dt, w);
    }
    expect(s.stops, isFalse);
    expect(_out(c, s), greaterThan(4));
    view.rails!.show(s, s.state, view.railPieces);
    for (final l in lamps) {
      expect(of(l).toSet(), hasLength(1), reason: l.node);
    }
    expect(view.rails!.broken, 1);
  });

  test('what broke is drawn broken, and whole again in a new drive', () async {
    final view = await AreaView.build(
      await prepareArea(('interchange', exportBytes('interchange'))),
      const {},
    );
    Future<DriveSession> drive() async => DriveSession(
      view,
      await CarView.build(
        await prepareCar(('car_hotHatch', exportBytes('car_hotHatch'))),
      ),
      smoke: await smokeKit(),
    );
    var s = await drive();
    expect(view.rails, isNotNull);
    final rail = _middleOf(view.area, 'parapet');
    final node = view.rails!.nodes[rail.node]!.single;
    List<int> own() => node.mesh!.indices.sublist(
      rail.first * 3,
      (rail.first + rail.count) * 3,
    );
    final whole = own(), all = node.mesh!.indices.length;
    final mesh = node.mesh;
    // The triangles the file names are the section's: they stand on it.
    for (final i in whole) {
      final p = node.mesh!.positions;
      final at = Vec3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]) - rail.from;
      final t = at.dot((rail.to - rail.from).normalized());
      expect(t, inInclusiveRange(-0.2, rail.length + 0.2));
      expect(at.dot(rail.front).abs(), lessThan(0.5));
    }

    rail.hit(100);
    s.advance(1 / 60, CarControls.none);
    expect(own().toSet(), hasLength(1), reason: 'hidden');
    expect(node.mesh!.indices, hasLength(all));
    expect(identical(node.mesh, mesh), isFalse, reason: 'sent again');
    final sent = node.mesh;
    expect(view.rails!.broken, 1);
    expect(s.breaks.loose, 9);
    expect(s.breaks.bursts, greaterThan(0));
    s.cull(16 / 9);
    for (var i = 0; i < 60 * 14; i++) {
      s.advance(1 / 60, CarControls.none);
    }
    expect(identical(node.mesh, sent), isTrue, reason: 'only once');
    expect(s.breaks.loose, 0, reason: 'they are cleared away');
    expect(s.breaks.bursts, 0);
    expect(RailMeshes.of(rail), view.rails);

    // The same area again: whole.
    s = await drive();
    expect(rail.stops, isTrue);
    expect(own(), whole);
    expect(view.rails!.broken, 0);
  });
}
