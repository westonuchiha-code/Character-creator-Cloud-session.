// Shield start view: the Weapon Creator's live preview of a shield, as
// the owner sees it: the first frame once the shield has loaded (the
// model takes a few seconds to build), a few seconds later, and after
// the camera is reset (L3). Each should show the shield's painted FRONT.
//
//   flutter test tool/shield_front_test.dart --dart-define=OUT=some/dir
//
// Options (all --dart-define=...):
//   OUT=dir           where the pictures go (default build/shield-front)
//   TAG=after         put in each file's name (before / after)
//   LOAD=3            seconds the model takes to build
//   SHIELDS=kiteShield,roundShield   which shields
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:character_creator/src/backdrops/backdrop.dart';
import 'package:character_creator/src/weapons/weapon_render.dart';
import 'package:character_creator/src/weapons/weapon_stage.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/shield-front');
const _tag = String.fromEnvironment('TAG', defaultValue: 'now');
const _load = int.fromEnvironment('LOAD', defaultValue: 3);
const _shields = String.fromEnvironment(
  'SHIELDS',
  defaultValue: 'kiteShield,roundShield',
);

/// Builds inline, but only once [open] is called (a slow background
/// build, as on the owner's PC).
class _SlowFactory extends WeaponFactory {
  _SlowFactory() : super(inline: true);
  final _gate = Completer<void>();
  void open() => _gate.complete();

  @override
  Future<WeaponModel> build(WeaponDesign d) async {
    await _gate.future;
    return super.build(d);
  }
}

void main() {
  setUp(() => TextureCache.instance.enabled = false);
  tearDown(() => TextureCache.instance.enabled = true);

  for (final id in _shields.split(',')) {
    testWidgets('$id starts from the front', (tester) async {
      tester.view.physicalSize = const Size(960, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final factory = _SlowFactory();
      final ctl = WeaponController(WeaponDesign(id));
      final cam = WeaponCam()..go('full');
      final key = GlobalKey<WeaponStageState>();
      await tester.pumpWidget(
        MaterialApp(
          home: WeaponStage(
            key: key,
            controller: ctl,
            factory: factory,
            cam: cam,
            backdrop: Backdrop.dark,
          ),
        ),
      );
      // The model takes a while to build.
      for (var i = 0; i < _load * 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      factory.open();
      for (var i = 0; i < 40 && key.currentState?.shown == null; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(key.currentState!.shown, isNotNull);
      Directory(_out).createSync(recursive: true);
      Future<void> grab(String name) async {
        await tester.pump(const Duration(milliseconds: 16));
        final st = key.currentState!;
        await tester.runAsync(() async {
          final img = await st.snapshot(const ui.Size(640, 480));
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$_out/${_tag}_${id}_$name.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
          img.dispose();
        });
      }

      await grab('1_first_frame');
      for (var i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await grab('2_four_seconds_later');
      // Turned round by hand, then L3.
      cam.drag(300, 0);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      cam.reset();
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await grab('3_after_reset');
      // Yaw of the camera against the shield's face (+x of the turned
      // stand): near 0 is head on, past ±pi/2 is its back.
      final turn = cam.turn;
      // ignore: avoid_print
      print(
        '$id: turn ${turn.toStringAsFixed(2)}, yaw '
        '${cam.yaw.toStringAsFixed(2)}',
      );
      await tester.pumpWidget(const SizedBox());
    });
  }
}
