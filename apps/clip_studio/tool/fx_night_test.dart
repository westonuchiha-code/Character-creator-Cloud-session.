// Review sheet: an effect in a Room Creator area by day, at dusk and at
// night, as a film shows it: the top row as it is drawn (every effect at
// its full brightness), the bottom row with the area's light on what of it
// takes the light (FxBook.load's `light`; EXPORTS.md, Effects: Light).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/fx_night_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=FX=tyre_smoke_heavy
import 'dart:io';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' as ck;
import 'package:clip_studio/src/drive.dart' show roadsideArea;
import 'package:clip_studio/src/fx_stage.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:vfx_kit/vfx_kit.dart' hide BlendMode, Key;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/fx_night');
const _name = String.fromEnvironment('FX', defaultValue: 'tyre_smoke_heavy');
const _w = 720, _h = 460;

void main() {
  testWidgets('an effect by day, at dusk and at night', (tester) async {
    await tester.runAsync(() async {
      await GpuRenderer.prepare();
      final fx = vfxLibrary.firstWhere((f) => f.name == _name);
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (final (col, time) in const [
        DayTime.day,
        DayTime.dusk,
        DayTime.night,
      ].indexed) {
        final area = withTimeOfDay(roadsideArea(1), time);
        final (ambient, sun) = outdoorLight(area);
        for (final (row, light) in [0xFFFFFFFF, fxLightIn(area)].indexed) {
          final scene = Scene(
            sky: 0xFF000000 | time.sky,
            skyHorizon: 0xFF000000 | time.horizon,
            fogColor: 0xFF000000 | time.horizon,
            fogNear: 30,
            fogFar: 90,
            ambient: ambient,
            sunColor: sun,
          );
          final room = await instantiateRoom(buildRoomModel(area));
          scene.root.add(room.root);
          final car = await instantiateCar(
            buildCarModel(CarKit.repair(const CarDesign())),
            lit: true,
          );
          scene.root.add(car.root);
          // (Off both back wheels.)
          final book = await FxBook.load(fx, light: light);
          final stage = FxStage();
          for (final z in [-0.7, 0.7]) {
            stage.add(
              FxCue(
                book,
                0,
                (_) => Vector3(-1.35, 0.05, z),
                aim: (_) => Vector3(-1, 0, 0),
              ),
            );
          }
          scene.root.add(stage.root);
          final cam = Camera(
            position: Vector3(-1.4, 1.7, 6.4),
            pitch: -0.14,
            fov: 45,
          );
          stage.place(cam, fx.ownDuration * 0.6);
          final img = await GpuRenderer().renderImage(
            scene,
            cam,
            ck.FacetLook.ps1.render.copyWith(lowRes: 240),
            width: _w,
            height: _h,
          );
          canvas.drawImage(
            img,
            ui.Offset(col * (_w + 8.0), row * (_h + 8.0)),
            ui.Paint(),
          );
        }
      }
      final sheet = await rec.endRecording().toImage(_w * 3 + 16, _h * 2 + 8);
      final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
      Directory(_out).createSync(recursive: true);
      File('$_out/fx_night_$_name.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
