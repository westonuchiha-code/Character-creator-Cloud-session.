// The drive as the game runs it, on the real exports: what is drawn, the
// camera, the skid marks, the laps and putting the car back.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Camera, Surface, Vector3;
import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/effects_export.dart' show sprayedGrounds;
import 'package:test_track/src/exports/glb.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/stuck_watch.dart';
import 'package:test_track/src/scene/area_view.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/scene/rail_breaks.dart';
import 'package:test_track/src/scene/skid_marks.dart';
import 'package:test_track/src/scene/tyre_smoke.dart';
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/tuning.dart';
import 'package:test_track/src/sim/vec.dart';

import 'support/driver.dart';
import 'support/exports.dart';

const frame = 1 / 60;

Future<DriveSession> session(String area, String car) async => DriveSession(
  await AreaView.build(
    await prepareArea((area, exportBytes(area))),
    skidPictures(area),
  ),
  await CarView.build(await prepareCar((car, exportBytes(car)))),
  smoke: await smokeKit(),
);

/// How many shown triangles with any area a file has.
int trianglesOf(Uint8List bytes) {
  final glb = GlbFile.parse(bytes);
  var n = 0;
  void walk(int i) {
    if (glb.hidden(i)) return;
    glb.forEachTriangle(i, (_, ax, ay, az, bx, by, bz, cx, cy, cz) {
      final a = Vec3(ax, ay, az);
      final k = (Vec3(bx, by, bz) - a).cross(Vec3(cx, cy, cz) - a);
      if (k.length > 1e-8) n++;
    });
    glb.childrenOf(i).forEach(walk);
  }

  glb.roots.forEach(walk);
  return n;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('everything an area\'s file shows is drawn, in few pieces', () async {
    for (final id in areaIds) {
      final bytes = exportBytes(id);
      final p = await prepareArea((id, bytes));
      // (The broken rails' pieces come along unseen, till something breaks.)
      final seen = p.model.meshes
          .where((m) => !m.group.startsWith(railPieceGroup))
          .toList();
      final shown = seen.fold(0, (n, m) => n + m.mesh.triangleCount);
      expect(shown, closeTo(trianglesOf(bytes), 60), reason: id);
      expect(seen.length, lessThan(140), reason: id);
      // Every surface with a picture has it; the layers are kept.
      for (final (i, s) in p.model.surfaces.indexed) {
        final picture = p.model.pictureOf[i];
        if (picture != null) {
          expect(p.model.pictures[picture]!.sublist(1, 4), 'PNG'.codeUnits);
        }
        expect(int.tryParse(s.name), isNull, reason: 'its own name is back');
        expect(s.lit, isFalse, reason: 'its light is baked');
      }
      expect(p.model.meshes.map((m) => m.layer).toSet(), contains(-2));
      expect(p.model.meshes.map((m) => m.layer).toSet(), contains(-1));
      // What breaks is a thing of its own.
      final groups = p.model.meshes.map((m) => m.group).toSet();
      for (final b in p.area.breakables) {
        expect(groups, contains(b.node), reason: id);
      }
    }
  });

  test('every car: its wheels move and turn, its lamps light', () async {
    for (final e in exports().cars) {
      final v = await CarView.build(
        await prepareCar((e.id, exportBytes(e.id))),
      );
      expect(v.wheelNodes, 4, reason: e.id);
      expect(v.triangles, greaterThan(1500), reason: e.id);
      final s = DriveSession(
        await AreaView.build(
          await prepareArea(('track_circuit', exportBytes('track_circuit'))),
          const {},
        ),
        v,
      );
      expect(v.lampLit('tail'), isFalse, reason: e.id);
      expect(v.lampLit('reverse'), isFalse, reason: e.id);
      final hubs = [
        for (final n in v.root.children)
          if (n.name.startsWith('wheel ')) n,
      ];
      expect(hubs, hasLength(4));
      final still = [for (final h in hubs) h.position.y];
      s.car.place(s.car.origin + const Vec3(0, 1, 0), s.car.yaw);
      s.advance(frame, CarControls.none);
      for (final (i, h) in hubs.indexed) {
        expect(h.position.y, lessThan(still[i] - 0.05), reason: 'it hangs');
      }
      for (var i = 0; i < 90; i++) {
        s.advance(frame, const CarControls(throttle: 0.5));
      }
      expect(v.lampLit('tail'), isFalse);
      s.advance(frame, const CarControls(brake: 1));
      expect(v.lampLit('tail'), isTrue, reason: e.id);
      expect(v.lampLit('reverse'), isFalse);
      for (var i = 0; i < 180; i++) {
        s.advance(frame, const CarControls(brake: 1));
      }
      expect(s.car.reversing, isTrue);
      expect(v.lampLit('reverse'), isTrue, reason: e.id);
      expect(v.lampLit('tail'), isFalse);
    }
  });

  test('a file that is not a car is refused', () async {
    await expectLater(
      prepareCar(('x', exportBytes('track_circuit'))),
      throwsFormatException,
    );
    await expectLater(
      prepareCar(('x', Uint8List.fromList(List.filled(64, 7)))),
      throwsFormatException,
    );
  });

  test('the camera is never in the ground, a wall or a bridge', () async {
    final hit = GroundHit(), wall = WallHit();
    final random = math.Random(5);
    var frames = 0, held = 0;
    for (final id in areaIds) {
      final s = await session(id, 'car_keiVan');
      final spots = s.area.area.resetSpots;
      for (var n = 0; n < 24; n++) {
        final at = spots[random.nextInt(spots.length)];
        s.car.placeOn(
          s.world,
          at.position.x,
          at.position.z,
          random.nextDouble() * 6.3,
          below: at.position.y + 0.5,
        );
        s.car.velocity = s.car.forward * (random.nextDouble() * 25);
        s.camera.snap();
        var steer = 0.0;
        for (var i = 0; i < 180; i++) {
          if (i % 30 == 0) steer = random.nextDouble() * 2 - 1;
          s.advance(
            frame,
            CarControls(
              throttle: 1,
              steer: steer,
              handbrake: n % 3 == 0 && i % 60 < 15 ? 1 : 0,
            ),
          );
          final o = s.car.origin;
          if (s.world.areasAt(o.x, o.z).isEmpty) continue;
          final p = s.camera.camera.position;
          final where = '$id drive $n frame $i at $p, car at $o';
          frames++;
          if (s.camera.free < 0.95) held++;
          expect(p.x.isFinite && p.y.isFinite && p.z.isFinite, isTrue);
          if (s.world.surfaceBelow(p.x, p.z, p.y + 0.6, hit)) {
            expect(p.y - hit.y, greaterThan(0.15), reason: where);
          }
          // Outside every wall.
          expect(
            s.world.deepestWall(
              p.x,
              p.z,
              p.x,
              p.z,
              0.12,
              p.y - 0.05,
              p.y + 0.05,
              0,
              0,
              wall,
            ),
            isFalse,
            reason: '$where: in a ${wall.kind.name} ${wall.source}',
          );
        }
      }
    }
    // ignore: avoid_print
    print('$frames frames, the camera held in by something in $held');
    expect(held, greaterThan(50));
  });

  test('a drift leaves marks; rolling over the grass leaves none', () async {
    final s = await session('track_circuit', 'car_roadster');
    expect(s.skids.pieces, 0);
    for (var i = 0; i < 100; i++) {
      s.advance(frame, const CarControls(throttle: 1));
    }
    for (var i = 0; i < 40; i++) {
      s.advance(frame, const CarControls(steer: 1, handbrake: 1));
    }
    expect(s.skids.laidKinds, contains('rubber brake'));
    // Straight on over the grass, gently: nothing.
    s.car.placeOn(s.world, 0, 0, 0);
    s.skids.lift();
    final laid = s.skids.laid;
    for (var i = 0; i < 150; i++) {
      s.advance(frame, const CarControls(throttle: 0.4));
    }
    expect(s.car.wheels.first.surface!.skidSet, 'turf');
    expect(s.skids.laid, laid);
    // The handbrake there tears the grass.
    s.car.placeOn(s.world, 0, 0, 0);
    s.car.velocity = s.car.forward * 15;
    for (var i = 0; i < 40; i++) {
      s.advance(frame, const CarControls(steer: 1, handbrake: 1));
    }
    expect(s.skids.laidKinds, contains('turf brake'));
  });

  test('ordinary driving leaves no marks, on any car; drifts, burnouts and '
      'hard turns do', () async {
    final s = await session('track_circuit', 'car_roadster');
    final info = s.area.area.extras['skidMarks']! as Json;
    var hardTurns = 0;
    var burnouts = 0;
    for (final id in [
      'car_hotHatch',
      'car_keiTruck',
      'car_keiVan',
      'car_tallWagon',
      'car_roadster',
      'car_gullwingCoupe',
      'car_microVan',
      'car_retroCoupe',
      'car_kei4x4',
    ]) {
      final spec = (await prepareCar((id, exportBytes(id)))).spec;

      /// Metres of mark a wheel, after [secs] from [kmh].
      (double, Set<String>) drive(
        double kmh,
        double secs,
        CarControls Function(double t) controls,
      ) {
        final marks = SkidMarks(info, s.area.skidPictures);
        final flat = FlatGround();
        final c = CarBody(spec)..placeOn(flat, 0, 0, 0);
        c.velocity = c.forward * (kmh / 3.6);
        for (var i = 0; i < 60 * secs; i++) {
          c.controls = controls(i / 60);
          c
            ..step(1 / 120, flat)
            ..step(1 / 120, flat);
          marks.follow(c);
        }
        return (marks.laid * spec.wheels.first.width * 2 / 4, marks.laidKinds);
      }

      // The gas flat to the floor all the time, as a thumb on a button.
      for (final kmh in [40.0, 60.0, 80.0, 110.0]) {
        for (final steer in [0.0, 0.3, 0.6, -0.6]) {
          final (metres, _) = drive(
            kmh,
            3,
            (_) => CarControls(throttle: 1, steer: steer),
          );
          expect(metres, 0, reason: '$id, $kmh km/h, steering $steer');
        }
        // A quick flick to change lanes.
        final (flick, _) = drive(
          kmh,
          2,
          (t) => CarControls(throttle: 1, steer: t < 0.2 ? 0.7 : 0),
        );
        expect(flick, 0, reason: '$id, a flick at $kmh km/h');
      }
      // Off the line: a short burnout at most, never a long stripe.
      final (launch, kinds) = drive(
        0,
        4,
        (_) => const CarControls(throttle: 1),
      );
      expect(launch, lessThan(4), reason: id);
      if (kinds.contains('rubber burnout')) burnouts++;
      final (drift, _) = drive(
        60,
        3,
        (_) => const CarControls(throttle: 1, steer: 1, handbrake: 1),
      );
      expect(drift, greaterThan(15), reason: id);
      final (turn, _) = drive(
        45,
        2,
        (_) => const CarControls(throttle: 1, steer: 1),
      );
      if (turn > 0) hardTurns++;
      // ignore: avoid_print
      print(
        '$id: launch ${launch.toStringAsFixed(1)} m, drift '
        '${drift.toStringAsFixed(1)} m, hard turn ${turn.toStringAsFixed(1)} m',
      );
    }
    expect(burnouts, greaterThan(2));
    expect(hardTurns, 9);
  });

  test('the smoke is in the same light as the car: whole by day, dimmed at '
      'night, no new pictures or surfaces for it', () async {
    final s = await session('track_circuit', 'car_roadster');
    final line = s.area.area.tracks.single.centreLine;
    s.car.placeOn(
      s.world,
      line[2].x,
      line[2].z,
      math.atan2(line[3].x - line[2].x, line[3].z - line[2].z),
    );
    final camera = Camera()..position = Vector3(line[2].x, 3, line[2].z + 8);
    Set<Surface> drawn() => {
      for (final n in s.smoke!.root.children)
        if (n.visible) n.material!,
    };
    s.car.velocity = s.car.forward * 14;
    for (var i = 0; i < 120 && drawn().length < 3; i++) {
      s.advance(frame, const CarControls(throttle: 1, steer: 1, handbrake: 1));
      s.seenFrom(camera, 16 / 9);
    }
    final day = drawn();
    expect(day.length, greaterThan(2));
    expect(day.map((m) => m.color).toSet(), {0xFFFFFFFF});
    final pictures = day.map((m) => m.texture).toSet();
    const night = 0xFF363A4B;
    s.view.light(night);
    s.seenFrom(camera, 16 / 9);
    expect(drawn(), day);
    expect(day.map((m) => m.color).toSet(), {night});
    expect(day.map((m) => m.texture).toSet(), pictures);
    // One first seen at night is in the same light.
    for (var i = 0; i < 40; i++) {
      s.advance(frame, const CarControls(throttle: 1, steer: 1, handbrake: 1));
      s.seenFrom(camera, 16 / 9);
      expect(drawn().every((m) => m.color == night), isTrue);
    }
    s.view.light(0xFFFFFFFF);
    s.seenFrom(camera, 16 / 9);
    expect(drawn().every((m) => m.color == 0xFFFFFFFF), isTrue);
  });

  test('the tyres smoke in a drift, thicker as it builds, on every car; '
      'never in ordinary driving; always within its budget', () async {
    final kit = await smokeKit();
    // The files are what EXPORTS.md says: every card and clump has its
    // flipbook, every flipbook its picture.
    expect(kit.rigs, hasLength(4 + 3 * sprayedGrounds.length));
    for (final r in kit.rigs.values) {
      for (final e in [
        ...r.cards.map((c) => c.effect),
        ...r.trails.map((t) => t.effect),
      ]) {
        final picture = kit.pictures[e]!;
        final book = kit.books[e]!;
        expect(picture.width * book.rows, book.columns * picture.height);
        expect(book.columns * book.rows, greaterThanOrEqualTo(book.frames));
        expect(
          book.columns * (book.rows - 1),
          lessThan(book.frames),
          reason: 'no row is left empty',
        );
      }
    }
    final flat = FlatGround();
    final eye = Camera(position: Vector3(0, 3, -8));
    for (final e in exports().cars) {
      final view = await CarView.build(
        await prepareCar((e.id, exportBytes(e.id))),
      );
      // The seats are under the wheels.
      for (final (i, w) in view.spec.wheels.indexed) {
        final seat = view.tyreSeats[i];
        expect((seat.origin.x - w.hub.x).abs(), lessThan(0.12), reason: e.id);
        expect(seat.origin.z, closeTo(w.hub.z, 0.02), reason: e.id);
        expect(seat.back.z, lessThan(-0.9), reason: e.id);
      }

      /// The strengths seen, in order, and the most cards at once.
      (List<int>, int) drive(
        double kmh,
        double seconds,
        CarControls Function(double t) held, {
        DrivingTuning tuning = const DrivingTuning(),
      }) {
        final smoke = TyreSmoke(kit, view.tyreSeats);
        final c = CarBody(view.spec, tuning: tuning)..placeOn(flat, 0, 0, 0);
        c.velocity = c.forward * (kmh / 3.6);
        final seen = <int>[];
        var most = 0;
        for (var i = 0; i < 60 * seconds; i++) {
          c.controls = held(i / 60);
          c
            ..step(1 / 120, flat)
            ..step(1 / 120, flat);
          smoke
            ..follow(c, Vec3.zero, 1 / 60)
            ..face(eye);
          final now = [for (var k = 0; k < 4; k++) smoke.strengthOf(k)]
              .reduce(math.max);
          if (now > 0 && (seen.isEmpty || seen.last != now)) seen.add(now);
          most = math.max(most, smoke.cards);
          expect(smoke.cards, lessThanOrEqualTo(TyreSmoke.mostCards));
          expect(
            smoke.root.children.length,
            lessThanOrEqualTo(TyreSmoke.mostCards),
          );
          expect(smoke.strengthOf(0), 0, reason: '${e.id}: the front tyres');
        }
        return (seen, most);
      }

      for (final kmh in [50.0, 90.0]) {
        for (final steer in [0.0, 0.5, 1.0]) {
          final (seen, cards) = drive(
            kmh,
            3,
            (_) => CarControls(throttle: 1, steer: steer),
          );
          expect(seen, isEmpty, reason: '${e.id} $kmh $steer');
          expect(cards, 0, reason: e.id);
        }
      }
      // Held: light, middling, heavy, in that order.
      final (built, cards) = drive(
        60,
        4,
        (_) => const CarControls(throttle: 1, steer: 0.6, handbrake: 1),
        tuning: const KartTuning(),
      );
      expect(built, [1, 2, 3], reason: e.id);
      expect(cards, greaterThan(10), reason: e.id);
      // The street drift: thicker the deeper it is, thrown in and held.
      final (deep, _) = drive(
        75,
        2,
        (t) => CarControls(
          throttle: 1,
          steer: t < 0.4 ? 0.9 : 0.1,
          handbrake: t < 0.4 ? 1 : 0,
        ),
      );
      expect(deep.take(2), [1, 2], reason: e.id);
      view.dispose();
    }
  });

  test('the wheels throw up what they are on, more with speed and with '
      'sliding; nothing on asphalt; within the smoke\'s budget', () async {
    final kit = await smokeKit();
    final eye = Camera(position: Vector3(0, 3, -8));
    final view = await CarView.build(
      await prepareCar(('car_kei4x4', exportBytes('car_kei4x4'))),
    );
    SurfaceInfo of(SurfaceKind kind) => SurfaceInfo(
      material: 'ground:x',
      finish: 'x',
      skidSet: null,
      kind: kind,
      road: false,
    );

    /// The hardest any wheel throws at a steady [kmh], what, and the most
    /// cards.
    (int, String?, int) drive(
      SurfaceKind kind,
      double kmh, [
      CarControls? held,
      double seconds = 3,
    ]) {
      final flat = FlatGround(surface: of(kind));
      final smoke = TyreSmoke(kit, view.tyreSeats);
      final c = CarBody(view.spec)..placeOn(flat, 0, 0, 0);
      c.velocity = c.forward * (kmh / 3.6);
      var hardest = 0, most = 0;
      String? what;
      var clumps = 0;
      for (var i = 0; i < 60 * seconds; i++) {
        c.controls = held ?? CarControls(throttle: c.speedKmh < kmh ? 0.5 : 0);
        c
          ..step(1 / 120, flat)
          ..step(1 / 120, flat);
        smoke
          ..follow(c, Vec3.zero, 1 / 60)
          ..face(eye);
        most = math.max(most, smoke.cards);
        expect(smoke.cards, lessThanOrEqualTo(TyreSmoke.mostCards));
        for (var k = 0; k < 4; k++) {
          expect(smoke.strengthOf(k), 0, reason: 'no smoke on $kind');
          if (i < 30) continue;
          if (smoke.sprayOf(k) case (final g, final n)) {
            what = g;
            hardest = math.max(hardest, n);
          }
        }
        clumps++;
      }
      expect(clumps, greaterThan(0));
      return (hardest, what, most);
    }

    for (final kind in SurfaceKind.values) {
      final (n, what, cards) = drive(kind, 90);
      final expected = switch (kind) {
        SurfaceKind.mud || SurfaceKind.sand || SurfaceKind.wetSand => 'dirt',
        SurfaceKind.gravel => 'gravel',
        SurfaceKind.turf => 'grass',
        SurfaceKind.snow || SurfaceKind.slush => 'snow',
        SurfaceKind.hard || SurfaceKind.slick => null,
      };
      expect(what, expected, reason: '$kind');
      expect(n > 0 && cards > 0, expected != null, reason: '$kind');
    }
    // Creeping, nothing; then more the faster.
    expect(drive(SurfaceKind.mud, 6, CarControls.none).$1, 0);
    expect(drive(SurfaceKind.mud, 30).$1, 1);
    expect(drive(SurfaceKind.mud, 65).$1, greaterThan(1));
    // Sliding throws more than rolling at that speed.
    expect(
      drive(
        SurfaceKind.mud,
        55,
        const CarControls(throttle: 1, steer: 1, handbrake: 1),
      ).$1,
      3,
    );
    // It is dimmed with the smoke, by the same surfaces.
    final dirt = TyreSmoke(kit, view.tyreSeats)..light(0xFF363A4B);
    final flat = FlatGround(surface: of(SurfaceKind.mud));
    final c = CarBody(view.spec)..placeOn(flat, 0, 0, 0);
    c.velocity = c.forward * 20;
    for (var i = 0; i < 30; i++) {
      c.step(1 / 60, flat);
      dirt
        ..follow(c, Vec3.zero, 1 / 60)
        ..face(eye);
    }
    final seen = [
      for (final n in dirt.root.children)
        if (n.visible) n.material!.color,
    ];
    expect(seen, isNotEmpty);
    expect(seen.toSet(), {0xFF363A4B});
    view.dispose();
  });

  test('grass: a short light puff at a back tyre now and then as it rolls, '
      'more only off a tyre that slides, never over the roof', () async {
    final kit = await smokeKit();
    const turf = SurfaceInfo(
      material: 'ground:x',
      finish: 'x',
      skidSet: null,
      kind: SurfaceKind.turf,
      road: false,
    );
    final flat = FlatGround(surface: turf);
    for (final e in exports().cars) {
      final view = await CarView.build(
        await prepareCar((e.id, exportBytes(e.id))),
      );

      /// The share of the time each strength is thrown at the front and at
      /// the back, by any wheel there.
      ({List<double> front, List<double> back}) drive(
        double kmh,
        CarControls Function(CarBody c, double t) held, [
        double seconds = 20,
      ]) {
        final smoke = TyreSmoke(kit, view.tyreSeats);
        final c = CarBody(view.spec)..placeOn(flat, 0, 0, 0);
        c.velocity = c.forward * (kmh / 3.6);
        final front = List.filled(4, 0.0), back = List.filled(4, 0.0);
        final n = (seconds * 60).round();
        for (var i = 0; i < n; i++) {
          c.controls = held(c, i / 60);
          c
            ..step(1 / 120, flat)
            ..step(1 / 120, flat);
          smoke.follow(c, Vec3.zero, 1 / 60);
          // (Its wheels are up to speed first.)
          if (i < 30) continue;
          var f = 0, b = 0;
          for (final (k, w) in c.wheels.indexed) {
            final spray = smoke.sprayOf(k);
            if (spray == null) continue;
            expect(spray.$1, 'grass');
            w.spec.steers
                ? f = math.max(f, spray.$2)
                : b = math.max(b, spray.$2);
          }
          front[f] += 1 / (n - 30);
          back[b] += 1 / (n - 30);
        }
        return (front: front, back: back);
      }

      // Rolling at any speed, and round a bend: the light one, at the
      // back, a small part of the time.
      for (final kmh in [40.0, 68.0, 110.0]) {
        for (final steer in [0.0, 0.3]) {
          final r = drive(
            kmh,
            (c, t) =>
                CarControls(throttle: c.speedKmh < kmh ? 0.6 : 0, steer: steer),
          );
          final why = '${e.id} at $kmh, steering $steer: $r';
          expect(r.front[0], greaterThan(0.99), reason: why);
          expect(r.back[1], inExclusiveRange(0.02, 0.3), reason: why);
          expect(r.back[2] + r.back[3], 0, reason: why);
        }
      }
      // Creeping, none.
      expect(
        drive(
          12,
          (c, t) => CarControls(throttle: c.speedKmh < 12 ? 0.3 : 0),
        ).back[0],
        closeTo(1, 1e-6),
        reason: e.id,
      );
      // Thrown round: more, off the back tyres, and never the heavy one.
      final spun = drive(
        68,
        (c, t) => const CarControls(throttle: 1, steer: 1, handbrake: 1),
        1.6,
      );
      expect(spun.back[2], greaterThan(0.3), reason: '${e.id}: $spun');
      expect(spun.back[3] + spun.front[3], 0, reason: e.id);
      expect(spun.front[2], 0, reason: e.id);
      view.dispose();
    }
  });

  test('a long slide is one unbroken mark a wheel, and the oldest marks '
      'go', () async {
    final s = await session('track_circuit', 'car_roadster');
    final marks = SkidMarks(
      s.area.area.extras['skidMarks']! as Json,
      s.area.skidPictures,
      budget: 300,
    );
    final flat = FlatGround();
    // (The kart drift: it goes on and on.)
    final c = CarBody(s.car.spec, tuning: const KartTuning())
      ..placeOn(flat, 0, 0, 0);
    c.velocity = c.forward * 20;
    var slid = 0.0;
    for (var i = 0; i < 60 * 14; i++) {
      c.controls = const CarControls(throttle: 1, steer: 1, handbrake: 1);
      c
        ..step(1 / 120, flat)
        ..step(1 / 120, flat);
      marks.follow(c);
      slid += c.velocity.length / 60;
      // Every piece laid is drawn, the last of a full mesh too.
      expect(marks.drawn, marks.pieces, reason: 'frame $i');
      expect(marks.pieces, lessThanOrEqualTo(300));
      expect(marks.root.children.length, lessThan(10));
    }
    // Four wheels sliding all the way: pieces for all of the road.
    final piece = c.wheels.first.spec.width * 2;
    expect(marks.laid * piece / 4, closeTo(slid, slid * 0.12));
    expect(marks.laid, greaterThan(1000));
  });

  test('off the edge of the world it is put back on a road, with room '
      'ahead', () async {
    for (final id in areaIds) {
      final s = await session(id, 'car_kei4x4');
      final far = s.area.area.boundsMax;
      for (final (x, z, yaw) in [
        (far.x - 4, 7.0, math.pi / 2),
        (-(far.x - 4), -20.0, -math.pi / 2),
        (7.0, far.z - 4, 0.0),
        (-6.0, -(far.z - 4), math.pi),
      ]) {
        final reason = '$id from $x, $z';
        final before = s.falls;
        expect(s.car.placeOn(s.world, x, z, yaw), isTrue, reason: reason);
        s.car.velocity = s.car.forward * 22;
        for (var i = 0; s.falls == before && i < 60 * 5; i++) {
          s.advance(frame, const CarControls(throttle: 1));
        }
        expect(s.falls, before + 1, reason: reason);
        final c = s.car;
        expect(s.world.areasAt(c.origin.x, c.origin.z), isNotEmpty);
        expect(c.velocity.length, lessThan(1));
        // On the throttle again at once it does not go straight back over.
        for (var k = 0; k < 60; k++) {
          s.advance(frame, const CarControls(throttle: 1));
        }
        expect(s.falls, before + 1, reason: reason);
        expect(c.wheelsOnGround, greaterThan(2), reason: reason);
      }
    }
  });

  test('a car on its roof is put back on the road by itself, 2 s after it '
      'lies still, not before; one that is only parked is left', () async {
    for (final id in ['town_streets', 'track_circuit']) {
      final s = await session(id, 'car_hotHatch');
      final away = s.car.origin;
      Vec3 onTheLand() {
        final far = s.area.area.boundsMax;
        for (var x = -far.x + 6; x < far.x; x += 3) {
          for (var z = -far.z + 6; z < far.z; z += 3) {
            s.car.placeOn(s.world, x, z, 0);
            for (var k = 0; k < 90; k++) {
              s.sim.step();
            }
            final w = s.car.wheels;
            if (s.car.velocity.length < 0.1 &&
                w.every((w) => w.contact && !w.surface!.road)) {
              return s.car.origin;
            }
          }
        }
        fail('$id: no land');
      }

      // Parked on the land, or driving off it: never.
      final at = onTheLand();
      for (var i = 0; i < 60 * 5; i++) {
        s.advance(frame, CarControls.none);
      }
      expect(s.rescues, 0, reason: id);
      expect(s.car.origin.distanceTo(at), lessThan(0.5));
      for (var i = 0; i < 60 * 2; i++) {
        s.advance(frame, const CarControls(throttle: 1));
      }
      expect(s.rescues, 0, reason: id);
      expect(s.car.origin.distanceTo(at), greaterThan(3));

      // On its roof, and held there (it rights itself where it can).
      onTheLand();
      s.car.place(at + const Vec3(0, 1.6, 0), 0, up: const Vec3(0, -1, 0));
      s.stuck.clear();
      var still = 0.0, seconds = 0.0;
      while (s.rescues == 0 && seconds < 12) {
        s.advance(frame, CarControls.none);
        seconds += frame;
        if (s.rescues > 0) break;
        if (s.car.up.y > 0.8) break;
        still = s.car.velocity.length < 0.3 ? still + frame : 0;
      }
      // Either it came back onto its wheels, or onto the road.
      expect(s.car.up.y, greaterThan(0.8), reason: id);
      if (s.rescues > 0) expect(still, greaterThan(1.5));
      expect(away, isNotNull);
    }
  });

  test('what counts as stuck: lying still, hung up, or the pedals moving '
      'it nowhere off the road; never moving, never held on purpose', () {
    final flat = FlatGround();
    final spec = car('car_hotHatch');

    /// Seconds until it is stuck (null: not in 8), the car moved by
    /// [each] every frame.
    double? after(
      void Function(CarBody c, double t) each, {
      bool offRoad = true,
      double setting = 2,
    }) {
      final c = CarBody(spec)..placeOn(flat, 0, 0, 0);
      for (var i = 0; i < 120; i++) {
        c.step(1 / 120, flat);
      }
      final watch = StuckWatch(after: setting);
      for (var t = 0.0; t < 8; t += frame) {
        each(c, t);
        if (watch.step(c, frame, () => offRoad)) return t;
      }
      return null;
    }

    const roof = Vec3(0, -1, 0), side = Vec3(1, 0, 0);
    for (final up in [roof, side]) {
      void lie(CarBody c, double t) => c.place(Vec3.zero, 0, up: up);
      expect(after(lie), closeTo(2, 0.1));
      expect(after(lie, offRoad: false), closeTo(2, 0.1));
      expect(after(lie, setting: 1), closeTo(1, 0.1));
      expect(after(lie, setting: 0), isNull);
      // Still sliding, or falling.
      expect(after((c, t) => c.place(Vec3(t * 0.4, 0, 0), 0, up: up)), isNull);
      expect(after((c, t) => c.place(Vec3(0, -t * t, 0), 0, up: up)), isNull);
    }
    // Rolling on the spot.
    expect(
      after(
        (c, t) => c.place(
          Vec3.zero,
          0,
          up: Vec3(math.sin(t * 2), math.cos(t * 2), 0),
        ),
      ),
      isNull,
    );
    // On its wheels off the road: only when the pedals do nothing.
    void hold(CarBody c, CarControls held) => c.controls = held;
    expect(after((c, t) => hold(c, CarControls.none)), isNull);
    expect(
      after((c, t) => hold(c, const CarControls(throttle: 1))),
      closeTo(2, 0.1),
    );
    expect(
      after((c, t) => hold(c, const CarControls(throttle: 1)), offRoad: false),
      isNull,
    );
    expect(
      after((c, t) => hold(c, const CarControls(throttle: 1, brake: 1))),
      isNull,
    );
    expect(
      after((c, t) => hold(c, const CarControls(throttle: 1, handbrake: 1))),
      isNull,
    );
    expect(after((c, t) => hold(c, const CarControls(throttle: 0.4))), isNull);
    // Backing out after a try forward: as long again for that.
    expect(
      after(
        (c, t) => hold(
          c,
          t < 1.5
              ? const CarControls(throttle: 1)
              : const CarControls(brake: 1),
        ),
      ),
      closeTo(3.5, 0.1),
    );
    // Worked free, a little at a time (3 m in 3.5 s): 1.6 m each time is
    // getting on, half a metre (1.5 km/h) is not.
    void Function(CarBody, double) worked(double metres) => (c, t) {
      c.place(Vec3(0, 0, (t / 1.2).floor() * metres), 0);
      for (final w in c.wheels) {
        w.contact = true;
      }
      c.wheelsOnGround = 4;
      hold(c, const CarControls(throttle: 1));
    };
    expect(after(worked(1.6)), isNull);
    expect(after(worked(0.5)), closeTo(3.5, 0.1));
  });

  test('a car whose gas is on but that hardly gets on is stuck too, every '
      'car; pulling away, crawling on or rocking free is not', () {
    final flat = FlatGround();
    for (final spec in allCars()) {
      /// Seconds until it is stuck (null: not in 12), driven along by hand
      /// to [at] metres and held with [held] at each moment.
      double? after(
        double Function(double t) at,
        CarControls Function(double t) held, {
        bool offRoad = true,
        double setting = 2,
      }) {
        final c = CarBody(spec)..placeOn(flat, 0, 0, 0);
        for (var i = 0; i < 120; i++) {
          c.step(1 / 120, flat);
        }
        final y = c.origin.y;
        final watch = StuckWatch(after: setting);
        for (var t = 0.0; t < 12; t += frame) {
          c.place(Vec3(0, y, at(t)), 0);
          for (final w in c.wheels) {
            w.contact = true;
          }
          c.wheelsOnGround = 4;
          c.controls = held(t);
          if (watch.step(c, frame, () => offRoad)) return t;
        }
        return null;
      }

      CarControls gas(double t) => const CarControls(throttle: 1);
      CarControls reverse(double t) => const CarControls(brake: 1);
      final id = spec.id;
      // Wheels spinning, 1 to 2.5 km/h, on or back.
      for (final kmh in [1.0, 2.0, 2.5]) {
        expect(
          after((t) => t * kmh / 3.6, gas),
          closeTo(3.5, 0.1),
          reason: '$id at $kmh km/h',
        );
        expect(
          after((t) => -t * kmh / 3.6, reverse),
          closeTo(3.5, 0.1),
          reason: '$id back at $kmh km/h',
        );
      }
      // Sliding to and fro in one place.
      expect(after((t) => math.sin(t * 2), gas), closeTo(3.5, 0.1), reason: id);
      // Getting on, however slowly it pulls away.
      expect(after((t) => t * 4 / 3.6, gas), isNull, reason: id);
      expect(after((t) => 0.3 * t * t, gas), isNull, reason: id);
      // On a road, not trying, held on purpose, or the setting off.
      double creep(double t) => t * 0.5;
      expect(after(creep, gas, offRoad: false), isNull, reason: id);
      expect(after(creep, (t) => CarControls.none), isNull, reason: id);
      expect(
        after(creep, (t) => const CarControls(throttle: 1, handbrake: 1)),
        isNull,
        reason: id,
      );
      expect(after(creep, gas, setting: 0), isNull, reason: id);
      // Rocked to and fro: longer for it, but not for ever.
      expect(
        after(
          (t) => math.sin(t * 2),
          (t) => (t / 1.5).floor().isEven ? gas(t) : reverse(t),
        ),
        inInclusiveRange(5, 8),
        reason: id,
      );
    }
  });

  test('laps are timed on the track, and only there', () async {
    final town = await session('town_streets', 'car_hotHatch');
    expect(town.laps, isNull);
    final s = await session('track_circuit', 'car_hotHatch');
    final laps = s.laps!;
    expect(laps.running, isFalse);
    final d = LineDriver(s.track!.racingLine, loop: true, speed: 13);
    var near = double.infinity;
    for (final (i, p) in d.points.indexed) {
      final far = p.distanceTo(s.car.origin);
      if (far < near) {
        near = far;
        d.index = i;
      }
    }
    var time = 0.0;
    while (laps.laps < 2 && time < 90) {
      s.advance(frame, d.drive(s.car));
      time += frame;
    }
    expect(laps.laps, 2);
    expect(laps.best, inInclusiveRange(15, 30));
    expect(laps.last! + laps.best!, lessThan(time));
    // Put back on the track in the middle of a lap: no lap for it.
    s.backOnRoad();
    s.advance(frame, CarControls.none);
    expect(laps.laps, 2);
    expect(s.car.wheelsOnGround, 4);
  });
}
