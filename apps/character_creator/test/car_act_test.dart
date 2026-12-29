// The Car Creator plays the car's feelings and status effects on the
// preview: the car moves, its effects are drawn, and with none picked it
// stands exactly as it did.
//   OUT=<dir> (--dart-define): a picture of each act in ACTS (or a few)
//   (with --enable-impeller --enable-flutter-gpu).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:car_kit/acts.dart' show ActView, carActs;
import 'package:car_kit/car_kit.dart';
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
  setUpAll(() async {
    if (_out.isNotEmpty) await GpuRenderer.prepare();
  });

  Future<CarStageState> stand(
    WidgetTester t,
    CarController ctl,
    CarCam cam,
    String? act,
  ) async {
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
final _factory = CarFactory(inline: true);
