// The Car Creator plays the car's feelings and status effects on the
// preview: the car moves, its effects are drawn, and with none picked it
// stands exactly as it did.
//   OUT=<dir> (--dart-define): a picture of each act in ACTS (or a few)
//   (with --enable-impeller --enable-flutter-gpu).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:car_kit/acts.dart'
    show ActRig, ActView, Fx, carActs, drawActEffect;
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_act.dart' show actFramesJob;
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/cars/car_stage.dart';
import 'package:character_creator/src/cars/car_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vfx_kit/vfx_kit.dart' as vfx;

const _out = String.fromEnvironment('OUT');
const _acts = String.fromEnvironment('ACTS');

Map<String, List<double>> _places(Car c, Node top) {
  final out = <String, List<double>>{};
  top.visit(Matrix4.identity(), (n, world) {
    if (n.name.isNotEmpty && c.model.pieces.any((p) => p.name == n.name)) {
      out[n.name] = [...world.storage];
    }
  });
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => _factory = CarFactory(inline: true));
  setUpAll(() async {
    if (_out.isNotEmpty) await GpuRenderer.prepare();
  });

  Future<CarStageState> stand(
    WidgetTester t,
    CarController ctl,
    CarCam cam,
    String? act, {
    bool night = false,
  }) async {
    await t.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 800,
          height: 600,
          child: CarStage(
            controller: ctl,
            factory: _factory,
            cam: cam,
            look: FacetLook.ps1,
            act: act,
            night: night,
          ),
        ),
      ),
    );
    final s = t.state<CarStageState>(find.byType(CarStage));
    for (var i = 0; i < 600; i++) {
      if (s.car != null && !s.busy && (s.actor != null) == (act != null)) {
        if (act == null || s.actor!.act!.name == act) break;
      }
      await t.runAsync(() => Future<void>.delayed(_wait));
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(s.actor?.act?.name, act);
    return s;
  }

  testWidgets('an act plays on the preview, and leaves the car as it was', (
    t,
  ) async {
    final ctl = CarController(), cam = CarCam();
    var s = await stand(t, ctl, cam, null);
    final c = s.car!;
    final was = _places(c, c.root);
    expect(was, isNotEmpty);
    for (final act in ['happy', 'status_healing', 'knocked_out']) {
      s = await stand(t, ctl, cam, act);
      expect(identical(s.car, c), isTrue);
      final a = s.actor!;
      var moved = 0.0;
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 80));
        expect(t.takeException(), isNull, reason: '$act ${a.time}');
        final now = _places(c, a.stage);
        for (final e in was.entries) {
          moved = [
            moved,
            for (var k = 12; k < 15; k++) (now[e.key]![k] - e.value[k]).abs(),
          ].reduce((x, y) => x > y ? x : y);
        }
      }
      expect(moved, greaterThan(0.02), reason: act);
    }
    s = await stand(t, ctl, cam, null);
    await t.pump(const Duration(milliseconds: 20));
    final now = _places(c, c.root);
    expect(now.keys.toSet(), was.keys.toSet());
    for (final e in was.entries) {
      for (var k = 0; k < 16; k++) {
        expect(now[e.key]![k], closeTo(e.value[k], 1e-4), reason: e.key);
      }
    }
    // A stunt drives round: the car stays in the picture all the way.
    for (final act in ['stunt_spin_wheelstand', 'stunt_swing_wheelstand']) {
      s = await stand(t, ctl, cam, act);
      var far = 0.0;
      for (var i = 0; i < 50; i++) {
        s.actor!.step(0.1);
        final at = s.actor!.where, look = s.shownBy;
        far = far > at.length ? far : at.length;
        final v = ActView(look, 800, 600).at(at + Vector3(0, 0.7, 0));
        expect(v.dx, inInclusiveRange(200, 600), reason: '${s.actor!.time}');
        expect(v.dy, inInclusiveRange(150, 450), reason: '${s.actor!.time}');
      }
      expect(far, greaterThan(3));
    }
    // A changed car goes on with the act it was playing.
    s = await stand(t, ctl, cam, 'happy');
    ctl.set(ctl.design.withPart('body', 'keiVan'));
    s.flushRebuild();
    s = await stand(t, ctl, cam, 'happy');
    for (var i = 0; i < 400 && (identical(s.car, c) || s.actor == null); i++) {
      await t.runAsync(() => Future<void>.delayed(_wait));
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(identical(s.car, c), isFalse);
    expect(s.actor!.act!.name, 'happy');
    await t.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('at night the smoke of an act goes dark, its fire does not', (
    t,
  ) async {
    await t.runAsync(() async {
      final car = await instantiateCar(
        buildCarModel(CarKit.repair(const CarDesign())),
      );
      final rig = ActRig(car);
      final view = ActView(Camera(position: Vector3(0, 0.5, 3)), 160, 160);
      // How bright a frame of [name] is drawn, its brightest and its mean.
      Future<(int, double)> drawn(String name, double at, int light) async {
        final fx = vfx.vfxLibrary.firstWhere((f) => f.name == name);
        final (px0, glow, n) = actFramesJob(fx)[(fx.frames * at).floor()];
        final rec = ui.PictureRecorder();
        final canvas = ui.Canvas(rec)
          ..drawColor(const Color(0xFF000000), BlendMode.src);
        drawActEffect(
          canvas,
          view,
          rig,
          Fx(fx, 0),
          await imageFromArgb(px0, n, n),
          Vector3(0, 0.5, 0),
          light: light,
          glow: glow == null ? null : await imageFromArgb(glow, n, n),
        );
        final img = await rec.endRecording().toImage(160, 160);
        final px = (await img.toByteData())!.buffer.asUint8List();
        var top = 0, sum = 0;
        for (var i = 0; i < px.length; i += 4) {
          final v = px[i] + px[i + 1] + px[i + 2];
          sum += v;
          if (v > top) top = v;
        }
        return (top, sum / (px.length / 4));
      }

      const day = 0xFFFFFFFF, night = 0xFF5F6B8B;
      final (smokeDay, _) = await drawn('tyre_smoke_heavy', 0.5, day);
      final (smokeNight, _) = await drawn('tyre_smoke_heavy', 0.5, night);
      expect(smokeNight, lessThan(smokeDay * 0.55));
      expect(smokeNight, greaterThan(smokeDay * 0.3));
      expect(
        await drawn('hit_spark', 0.1, night),
        await drawn('hit_spark', 0.1, day),
      );
      // Both in one picture: its fire as bright, the whole darker.
      final (fireDay, allDay) = await drawn('fire_engine_medium', 0.5, day);
      final (fireNight, allNight) = await drawn(
        'fire_engine_medium',
        0.5,
        night,
      );
      expect(fireNight, closeTo(fireDay, 12));
      expect(allNight, lessThan(allDay * 0.95));
    });
    // The night preview says so to the act it plays.
    final ctl = CarController(), cam = CarCam();
    final s = await stand(t, ctl, cam, 'happy', night: true);
    expect(s.actor!.light, 0xFF5F6B8B);
    await stand(t, ctl, cam, 'happy');
    expect(s.actor!.light, 0xFFFFFFFF);
    await t.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('every feeling and status effect is on the Feelings pages', (
    t,
  ) async {
    final cat = carCategories.firstWhere((c) => c.id == carActsCategory);
    final picked = <String?>[];
    final ctx = CarCtx(
      CarController(),
      FacetLook.ps1,
      CarThumbs(_factory, enabled: false),
      onAct: picked.add,
    );
    for (final p in cat.pages) {
      final row = p.rows(ctx).whereType<ChoiceRow>().single;
      expect({
        for (final c in row.choices) c.label,
      }, hasLength(row.choices.length));
      for (final c in row.choices) {
        c.pick();
      }
    }
    expect(picked.whereType<String>().toSet(), {
      for (final a in carActs) a.name,
    });
  });

  testWidgets('pictures of acts', skip: _out.isEmpty, (t) async {
    Directory(_out).createSync(recursive: true);
    final want = _acts.isEmpty
        ? ['crying', 'status_healing', 'status_burning', 'status_stronger']
        : _acts.split(',');
    final ctl = CarController(), cam = CarCam();
    ctl.set(ctl.design.withPart('headlights', 'popUp'));
    for (final act in want) {
      final s = await stand(t, ctl, cam, act);
      for (final at in [0.6, 1.6, 2.4, 3.4]) {
        s.actor!.step((at - s.actor!.time) % s.actor!.act!.seconds);
        await t.runAsync(() async {
          final img = await s.snapshot(const ui.Size(640, 480));
          final b = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$_out/${act}_$at.png')
              .writeAsBytesSync(b!.buffer.asUint8List());
        });
      }
    }
    await t.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 10)));
}

const _wait = Duration(milliseconds: 20);
// (One a test: a car it keeps was finished on its own test's clock, and
// waiting for that one in the next test would never end.)
CarFactory _factory = CarFactory(inline: true);
