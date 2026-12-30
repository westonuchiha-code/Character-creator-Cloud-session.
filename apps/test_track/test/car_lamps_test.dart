// The car's lamps at night: read from its export, on by the world's clock,
// and the light they throw.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/car_export.dart';
import 'package:test_track/src/exports/glb.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/car_lamps.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/vec.dart';

import 'support/exports.dart';
import 'support/standin.dart';

Vec3 _v(Vector3 v) => Vec3(v.x, v.y, v.z);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every car throws the light its file says', () {
    for (final e in exports().cars) {
      final glb = GlbFile.parse(exportBytes(e.id));
      final lamps = carLampsOf(e.id, glb);
      final heads = lamps.where((l) => l.kind == 'head').toList();
      expect(heads, hasLength(2), reason: e.id);
      for (final l in lamps) {
        if (['head', 'tail', 'brake', 'reverse'].contains(l.kind)) {
          expect(l.beam, isNotNull, reason: '${e.id} ${l.node}');
        }
      }
      const tuning = LampTuning();
      final lights = CarLampLights(lamps);
      final scene = Scene();
      final turned =
          Quat.axisAngle(Vec3.unitY, 0.7) * Quat.axisAngle(Vec3.unitX, 0.2);
      const at = Vec3(10, 4, -3);
      void shine({
        bool on = true,
        bool brake = false,
        bool reverse = false,
        double kmh = 0,
        int onThings = 0xFFFFFFFF,
      }) => lights.shine(
        scene,
        on: on,
        brake: brake,
        reverse: reverse,
        at: at,
        turned: turned,
        kmh: kmh,
        onThings: onThings,
      );
      List<SpotLight> now() => scene.lights.cast<SpotLight>();

      shine();
      expect(now(), hasLength(5), reason: 'two head, their spill, two tail');
      for (final (kmh, high) in [(0.0, false), (150.0, true)]) {
        shine(kmh: kmh);
        for (final h in heads) {
          final b = high ? h.highBeam! : h.beam!;
          // Over the lamp, aimed at the road as far off as it reaches.
          final up = h.position + const Vec3(0, 6.5, 0);
          final l = now().singleWhere(
            (l) => (_v(l.position) - at - turned.rotate(up)).length < 1e-4,
          );
          final way = turned.unrotate(_v(l.direction));
          final meets = up + way * (up.y / -way.y);
          expect(meets.z - up.z, closeTo(b.range, 0.1));
          expect(meets.x, closeTo(h.position.x, 0.1));
          expect(l.range, closeTo(b.range * tuning.reach, 1e-6));
          expect(l.outer, closeTo(b.cone * tuning.wide, 1e-6));
          expect(l.inner, 0, reason: 'it fades from its middle: no edge');
          expect(l.intensity, closeTo(b.strength * tuning.power, 0.01));
        }
      }
      double red() => now()
          .where((l) => l.range < 10 && l.color & 0xFF < 0x80)
          .fold(0, (a, l) => a + l.intensity);
      final tails = red();
      shine(brake: true);
      expect(red(), greaterThan(tails * 1.5), reason: 'brakes are brighter');
      shine(reverse: true);
      expect(now(), hasLength(7));
      // The darker the hour's colours, the more the beams must give.
      shine(onThings: 0xFF404040);
      final dark = now().map((l) => l.intensity).reduce(math.max);
      shine();
      final day = now().map((l) => l.intensity).reduce(math.max);
      expect(dark, closeTo(day * 255 / 64, 0.05));
      // Off: none left behind.
      shine(on: false);
      expect(scene.lights, isEmpty);
    }
  });

  test('the road is lit to race by, and nothing near burns out', () {
    final lamps = carLampsOf(
      'car_hotHatch',
      GlbFile.parse(exportBytes('car_hotHatch')),
    );
    // The hour's light at night on the tracks.
    const night = 0xFF363A4B;
    for (final tuning in const [LampTuning(), LampTuning.cheap()]) {
      final lights = CarLampLights(lamps, tuning: tuning);
      final scene = Scene();
      lights.shine(
        scene,
        on: true,
        brake: false,
        reverse: false,
        at: Vec3.zero,
        turned: Quat.identity,
        kmh: 100,
        onThings: night,
      );
      expect(lights.lit, tuning.merged ? 2 : 5);
      // How many times brighter a place is than with no lamps (engine3d's
      // own sum).
      double at(Vec3 p, Vec3 n) {
        var sum = 1.0;
        for (final l in scene.lights.cast<SpotLight>()) {
          final to = _v(l.position) - p, d = to.length, r = d / l.range;
          final inner = math.cos(l.inner * math.pi / 180);
          final outer = math.cos(l.outer * math.pi / 180);
          final c = -to.dot(_v(l.direction)) / d;
          sum +=
              l.intensity *
              math.max(0, n.dot(to) / d) /
              (1 + 4 * r * r) *
              ((c - outer) / (inner - outer)).clamp(0.0, 1.0);
        }
        return sum;
      }

      double road(double z, [double x = 0]) => at(Vec3(x, 0, z), Vec3.unitY);
      final shown = [
        for (final z in [6.0, 10.0, 20.0, 30.0, 45.0, 60.0, 80.0])
          '${z.round()} m ${road(z).toStringAsFixed(1)}',
      ];
      // ignore: avoid_print
      print('the road, times brighter: ${shown.join(', ')}');
      expect(road(30), greaterThan(2.2));
      expect(road(60), greaterThan(1.5));
      expect(road(80), greaterThan(1.25));
      expect(road(20, 6), greaterThan(1.8), reason: 'the verge');
      // No edge: never a big step from one metre to the next.
      for (var z = 4.0; z < 100; z++) {
        expect(road(z + 1) / road(z), inInclusiveRange(0.8, 1.3), reason: '$z');
      }
      // A board facing the car: at most about twice its look by day.
      for (var z = 6.0; z < 100; z++) {
        final lit = at(Vec3(0, 1.2, z), const Vec3(0, 0, -1));
        expect(lit * 0x3A / 255, lessThan(2.3), reason: '$z m');
      }
    }
  });

  test(
    'the world\'s clock switches them, and no mesh is made for it',
    () async {
      await standinMap();
      final place = await WorldPlace.open(
        standinSource,
        'standin.world.json',
        gpu: false,
        hour: 12,
      );
      addTearDown(place.leave);
      final view = await CarView.build(
        await prepareCar(('car_hotHatch', exportBytes('car_hotHatch'))),
      );
      final s = DriveSession.inPlace(place, view)..beams = true;
      final st = place.streamer..clock.hoursPerSecond = 0;
      Future<void> at(double hour) async {
        st.clock.hour = hour;
        final o = s.car.origin;
        await st.settle(o.x, o.z);
        s.advance(1 / 60, CarControls.none);
        s.cull(16 / 9);
      }

      List<Surface> lit() => [
        for (final h in st.held)
          for (final v in [?h.full, ?h.far])
            for (final m in v.meshes)
              if (m.node.material!.lit) m.node.material!,
      ];
      await at(12);
      expect(view.lampLit('head'), isFalse);
      expect(view.lampLit('tail'), isFalse);
      expect(s.scene.lights, isEmpty);
      expect(lit(), isEmpty);

      await at(22);
      expect(view.lampLit('head'), isTrue);
      expect(view.lampLit('dash'), isTrue);
      expect(view.lampLevel('tail'), closeTo(0.6, 0.01));
      expect(s.scene.lights, hasLength(5));
      // (Where no lamp shines the world must look as it is baked.)
      expect(s.scene.ambient, 0xFFFFFFFF);
      expect(s.scene.sunColor & 0xFFFFFF, 0);
      expect(lit(), isNotEmpty);
      for (final m in lit()) {
        expect(takesLight(m), isTrue);
      }
      for (final h in st.held) {
        for (final m in h.far?.meshes ?? const <Never>[]) {
          expect(m.node.material!.lit, isFalse);
        }
        for (final m in h.full?.meshes ?? const <Never>[]) {
          final surface = m.node.material!;
          expect(surface.lit, takesLight(surface), reason: surface.name);
        }
      }

      // Driving with the lamps on sends no mesh again.
      List<Mesh> meshes() => [
        for (final h in st.held)
          if (h.full case final full?)
            for (final m in full.meshes) m.node.mesh!,
      ];
      final before = meshes();
      for (var i = 0; i < 5; i++) {
        s.advance(1 / 60, const CarControls(throttle: 1));
        s.cull(16 / 9);
      }
      final after = meshes();
      expect(after.length, before.length);
      for (final (i, m) in before.indexed) {
        expect(identical(after[i], m), isTrue);
      }

      // The brakes: brighter than the tails.
      s.car.velocity = s.car.forward * 12;
      s.advance(1 / 60, const CarControls(brake: 1));
      expect(view.lampLevel('tail'), 1);
      // By day again: all off.
      await at(12);
      expect(view.lampLit('head'), isFalse);
      expect(s.scene.lights, isEmpty);
      expect(lit(), isEmpty);
    },
  );
}
