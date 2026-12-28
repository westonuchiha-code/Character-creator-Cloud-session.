// The wipers, the washers' nozzles and the pop-up lamps' own lids on every
// body: a row a body, the windscreen close with the wipers parked, half
// way and all the way over; the whole car with one lamp winking.
//
// Run: flutter test tool/wiper_sheet_test.dart --enable-impeller
//        --enable-flutter-gpu --dart-define=OUT=<file.png> (BODIES=a,b)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'wipers.png');
const _bodies = String.fromEnvironment('BODIES');
const _w = 460, _h = 300;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  test('wiper sheet', () async {
    final gpu = GpuRenderer();
    final want = _bodies.isEmpty ? null : _bodies.split(',');
    final bodies = [
      for (final b in carBodies)
        if (want == null || want.contains(b.id)) b,
    ];
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (row, b) in bodies.indexed) {
      final car = await buildCar(
        CarKit.repair(
          CarDesign(
            parts: {'body': b.id, 'headlights': 'popUp'},
            colors: {'paint': 0xFF000000 | 0x3C9CE8 ^ (row * 0x2A1530)},
          ),
        ),
      );
      final pane = ScreenPane.of(car.model.pieces)!;
      final scene = Scene(sky: 0xFF8A8894)..root.add(car.root);
      final middle = pane.at(0, pane.tall * 0.42);
      for (final (i, (open, shot)) in [
        (<String, double>{}, CarShot(middle, 1.25, -0.42, 1.25)),
        (
          {for (final id in wiperIds) id: 0.5},
          CarShot(middle, 1.25, -0.42, 1.25),
        ),
        (
          {for (final id in wiperIds) id: 1.0},
          CarShot(middle, 1.25, -0.42, 1.25),
        ),
        (
          {lampLidsId: 1.0, lampWinkId(CarSide.right): 1.0},
          CarShot(Vector3(0.2, b.height * 0.45, 0), 2.6, -0.2, 1.05),
        ),
      ].indexed) {
        car.pose = CarPose(
          open,
          i == 3 ? const CarLights(beam: Beam.low) : CarLights.off,
        );
        final image = await gpu.renderImage(
          scene,
          shot.camera(),
          const RenderOptions(lowRes: 0, wobble: false, fog: false),
          width: _w,
          height: _h,
        );
        canvas.drawImage(
          image,
          ui.Offset(i * _w.toDouble(), row * _h.toDouble()),
          ui.Paint(),
        );
      }
      car.dispose();
    }
    final image = await rec.endRecording().toImage(_w * 4, _h * bodies.length);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File(_out).writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
